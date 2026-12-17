"""Regression tests for Freefall 0.3.0 Mac patch. No credentials, display or live input."""

import asyncio
import json
import os
import sys
from unittest.mock import AsyncMock

import pytest

from freefall import catalog
from freefall.audio.sources import read_wav, write_wav
from freefall.commands import Command, parse_line, quote
from freefall.config import Config, ConfigError, load_config
from freefall.server.session import Session
from freefall.tasks import TaskStore


@pytest.mark.parametrize(
    ("value", "expected"), [("1 ", True), (" yES", True), ("tRue", True), (" off ", False), ("0", False)]
)
def test_bool(monkeypatch, value, expected):
    monkeypatch.setenv("FREEFALL_CONFIRMATIONS", value)
    assert load_config().confirmations is expected


@pytest.mark.parametrize("value", ["enabled", "", "flase", "2"])
def test_invalid_bool_is_an_error(monkeypatch, value):
    monkeypatch.setenv("FREEFALL_CONFIRMATIONS", value)
    with pytest.raises(ConfigError, match="FREEFALL_CONFIRMATIONS"):
        load_config()


@pytest.mark.parametrize(
    ("user", "app", "keep"),
    [
        ("claude:sonnet", "anthropic:haiku", True),
        ("google:gemini", "gemini:flash", True),
        ("openrouter:google/gemini", "openrouter:anthropic/haiku", False),
        ("ollama:mine", "vllm:other", False),
        ("claude:sonnet", "openai:test", False),
    ],
)
def test_provider_identity(tmp_path, monkeypatch, user, app, keep):
    monkeypatch.delenv("FREEFALL_PROVIDER", raising=False)
    p = tmp_path / "test.toml"
    p.write_text(f'provider="{user}"')
    assert load_config(p, app_provider=app).provider == (user if keep else app)


@pytest.mark.skipif(os.name != "posix", reason="POSIX file modes")
def test_catalog_first_and_existing_task_permissions(tmp_path):
    old = os.umask(0o022)
    try:
        d = tmp_path / "appdata"
        catalog._write_cache(d / "catalog" / "example.json", 0, [])
        assert d.stat().st_mode & 0o777 == 0o700
        path = d / "tasks.sqlite"
        store = TaskStore(path)
        store.add("sample")
        store.close()
        assert path.stat().st_mode & 0o777 == 0o600
        path.chmod(0o644)
        store = TaskStore(path)
        try:
            assert store.db.execute("SELECT title FROM tasks").fetchone() == ("sample",)
            assert path.stat().st_mode & 0o777 == 0o600
        finally:
            store.close()
    finally:
        os.umask(old)


def test_overflow_never_truncates_previous_audio(tmp_path):
    path = tmp_path / "sample.wav"
    write_wav(path, b"\x00\x00", 16000)
    before = path.read_bytes()
    with pytest.raises(ValueError):
        write_wav(path, b"\x00\x00", 2**31)
    assert path.read_bytes() == before
    assert read_wav(path) == (b"\x00\x00", 16000)


@pytest.mark.parametrize(
    "value",
    [
        r"C:\temp\notes.txt",
        r"\\server\notes\test",
        r"C:\Users\me\notes.txt",
        "她说“好”",
        "It’s „gut“",
        "one\ntwo\tthree",
    ],
)
def test_text_is_preserved(value):
    for raw in [quote(value), '"' + value + '"'] if "\n" not in value else [quote(value)]:
        for prefix in ("type ", "type #1 "):
            parsed = parse_line(prefix + raw, elements={1: {"enabled": True}})
            assert isinstance(parsed, Command)
            assert parsed.args["text"] == value
    assert parse_line("type “It’s fine”").args["text"] == "It’s fine"


def test_recording_ids_stay_with_the_right_error(monkeypatch):
    from freefall.server import session as session_module

    async def check():
        s = Session(Config())
        s.emit = AsyncMock()
        pending = asyncio.Event()

        async def delayed_failure(pcm):
            await pending.wait()
            raise OSError("local test")

        s.transcribe = delayed_failure
        monkeypatch.setattr(session_module, "heard_speech", lambda *_: True)

        async def record(name):
            s.audio.extend(b"\0\0" * 50)
            await s.receive(json.dumps({"type": "input.audio.end", "data": {"recording_id": name}}))

        try:
            await record("A")
            await record("B")
            assert s.emit.await_args.kwargs["code"] == "audio_busy"
            assert s.emit.await_args.kwargs["recording_id"] == "B"
            pending.set()
            await s.transcription
            assert s.emit.await_args.kwargs["speech_fallback"] is True
            assert s.emit.await_args.kwargs["recording_id"] == "A"
        finally:
            await s.close()

    asyncio.run(check())


@pytest.mark.skipif(not sys.platform.startswith("linux"), reason="Linux CLI fallback")
def test_simulated_demo_only(tmp_path, monkeypatch, capsys):
    from freefall.cli import main

    monkeypatch.setenv("FREEFALL_DATA_DIR", str(tmp_path / "data"))
    assert (
        main(["run", "--provider", "fake:demo", "--decider", "local", "--text", "hi", "--runs-dir", str(tmp_path)]) == 0
    )
    out = capsys.readouterr().out
    assert "simulated screen" in out and "result: done" in out
