#!/usr/bin/env python3
"""Small Telegram polling bot, launched by the Helix Python bridge."""

import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request


def api_call(token: str, method: str, payload: dict, timeout: int = 40) -> dict:
    url = f"https://api.telegram.org/bot{urllib.parse.quote(token, safe='')}/{method}"
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        result = json.load(response)
    if not result.get("ok"):
        raise RuntimeError(f"Telegram API rejected {method}")
    return result


def main() -> int:
    token = os.environ.get("HELIX_TELEGRAM_TOKEN", "").strip()
    if not token:
        print("Set HELIX_TELEGRAM_TOKEN before starting the bot.", file=sys.stderr)
        return 2

    offset = 0
    print("Telegram echo bot is running. Stop it with Ctrl+C.", flush=True)
    while True:
        result = api_call(
            token,
            "getUpdates",
            {"offset": offset, "timeout": 30, "allowed_updates": ["message"]},
        )
        for update in result.get("result", []):
            offset = update["update_id"] + 1
            message = update.get("message", {})
            text = message.get("text")
            chat_id = message.get("chat", {}).get("id")
            if not text or chat_id is None:
                continue
            reply = "Send me a message and I will echo it." if text.startswith("/start") else text
            api_call(token, "sendMessage", {"chat_id": chat_id, "text": reply})


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nBot stopped.", file=sys.stderr)
    except (urllib.error.URLError, TimeoutError, OSError, ValueError, RuntimeError) as exc:
        print(f"Bot stopped after an error: {exc}", file=sys.stderr)
        raise SystemExit(1)
