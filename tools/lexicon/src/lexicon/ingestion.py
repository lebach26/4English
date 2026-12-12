"""Tải tệp nguồn: thử lại có giãn cách mũ + nhiễu, giới hạn thời gian, tải
tiếp khi bị ngắt (HTTP Range), mã băm SHA-256, không ghi đè bản cũ.

Bố cục thư mục thô:

    data/raw/<source>/<sha256[:12]>/<tên tệp>     tệp đã tải (bất biến)
    data/raw/<source>/manifest.json               lịch sử các lần lấy
    data/raw/<source>/.partial/<tên tệp>.part     đang tải dở

Cùng nội dung → cùng thư mục băm → lần chạy lại không tạo bản sao.
"""

from __future__ import annotations

import hashlib
import json
import logging
import random
import shutil
import time
import urllib.error
import urllib.request
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Callable

from .registry import Source, SourceFile

log = logging.getLogger(__name__)

# HTTP header chỉ nhận latin-1: giữ ASCII.
USER_AGENT = "gaplai-lexicon/0.1 (open-data pipeline; sequential, polite)"


@dataclass(frozen=True)
class FetchedFile:
    source: str
    name: str
    path: Path
    sha256: str
    size: int
    origin: str


class FetchError(RuntimeError):
    pass


def sha256_of(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


Opener = Callable[[urllib.request.Request, float], object]


def _default_open(req: urllib.request.Request, timeout: float):  # pragma: no cover - mạng thật
    return urllib.request.urlopen(req, timeout=timeout)


class Downloader:
    def __init__(
        self,
        raw_dir: Path,
        *,
        retries: int = 4,
        base_delay: float = 1.0,
        timeout: float = 60.0,
        min_interval: float = 1.0,
        opener: Opener = _default_open,
        sleep: Callable[[float], None] = time.sleep,
    ) -> None:
        self.raw_dir = raw_dir
        self.retries = retries
        self.base_delay = base_delay
        self.timeout = timeout
        self.min_interval = min_interval  # lịch sự với máy chủ: tuần tự, có nghỉ
        self._open = opener
        self._sleep = sleep
        self._last_request = 0.0

    # ------------------------------------------------------------------ public
    def fetch(self, source: Source, *, dry_run: bool = False) -> list[FetchedFile]:
        out: list[FetchedFile] = []
        for f in source.files:
            if dry_run:
                log.info("[dry-run] %s: sẽ lấy %s", source.key, f.url or f.path)
                continue
            out.append(self._fetch_one(source.key, f))
        return out

    # ----------------------------------------------------------------- private
    def _fetch_one(self, key: str, f: SourceFile) -> FetchedFile:
        src_dir = self.raw_dir / key
        src_dir.mkdir(parents=True, exist_ok=True)
        if f.path:
            local = (Path(__file__).resolve().parents[2] / "config" / f.path).resolve()
            if not local.exists():
                raise FetchError(f"{key}: không thấy tệp cục bộ {local}")
            return self._store(key, f.name, local, origin=f"file:{local}", copy=True)

        assert f.url
        partial = src_dir / ".partial" / f"{f.name}.part"
        partial.parent.mkdir(parents=True, exist_ok=True)
        self._download_with_retries(f.url, partial)
        return self._store(key, f.name, partial, origin=f.url, copy=False)

    def _download_with_retries(self, url: str, partial: Path) -> None:
        attempt = 0
        while True:
            try:
                self._download(url, partial)
                return
            except (urllib.error.URLError, TimeoutError, ConnectionError, OSError) as e:
                if isinstance(e, urllib.error.HTTPError) and e.code in {400, 401, 403, 404, 410, 451}:
                    raise FetchError(f"{url}: HTTP {e.code} (không thử lại)") from e
                attempt += 1
                if attempt > self.retries:
                    raise FetchError(f"{url}: thất bại sau {self.retries} lần thử lại: {e}") from e
                delay = self.base_delay * (2 ** (attempt - 1)) * (0.5 + random.random())
                log.warning("%s: lỗi %s, thử lại lần %d sau %.1fs", url, e, attempt, delay)
                self._sleep(delay)

    def _download(self, url: str, partial: Path) -> None:
        wait = self.min_interval - (time.monotonic() - self._last_request)
        if wait > 0:
            self._sleep(wait)
        self._last_request = time.monotonic()

        have = partial.stat().st_size if partial.exists() else 0
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        if have:
            req.add_header("Range", f"bytes={have}-")
        resp = self._open(req, self.timeout)
        status = getattr(resp, "status", 200)
        mode = "ab" if have and status == 206 else "wb"  # máy chủ bỏ qua Range → tải lại
        with partial.open(mode) as out:
            while True:
                chunk = resp.read(1 << 16)
                if not chunk:
                    break
                out.write(chunk)

    def _store(self, key: str, name: str, file: Path, *, origin: str, copy: bool) -> FetchedFile:
        digest = sha256_of(file)
        dest_dir = self.raw_dir / key / digest[:12]
        dest = dest_dir / name
        if dest.exists():
            if not copy:
                file.unlink()
        else:
            dest_dir.mkdir(parents=True, exist_ok=True)
            if copy:
                shutil.copy2(file, dest)
            else:
                file.replace(dest)
        size = dest.stat().st_size
        self._record(key, name, digest, size, origin)
        return FetchedFile(key, name, dest, digest, size, origin)

    def _record(self, key: str, name: str, digest: str, size: int, origin: str) -> None:
        manifest = self.raw_dir / key / "manifest.json"
        data = json.loads(manifest.read_text(encoding="utf-8")) if manifest.exists() else []
        if not any(r["sha256"] == digest and r["name"] == name for r in data):
            data.append(
                {
                    "name": name,
                    "sha256": digest,
                    "size": size,
                    "origin": origin,
                    "retrieved_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                }
            )
            manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def latest_files(raw_dir: Path, key: str) -> dict[str, FetchedFile]:
    """Bản mới nhất của mỗi tệp của nguồn, theo manifest."""
    manifest = raw_dir / key / "manifest.json"
    if not manifest.exists():
        return {}
    out: dict[str, FetchedFile] = {}
    for r in json.loads(manifest.read_text(encoding="utf-8")):
        path = raw_dir / key / r["sha256"][:12] / r["name"]
        if path.exists():
            out[r["name"]] = FetchedFile(key, r["name"], path, r["sha256"], r["size"], r["origin"])
    return out
