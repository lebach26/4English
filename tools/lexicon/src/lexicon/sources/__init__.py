"""Bộ đọc riêng của từng nguồn. Mỗi bộ nhận {tên tệp: đường dẫn} và sinh các
`Batch` theo luồng (từng mục từ hoặc từng nhóm), không nạp cả nguồn vào bộ nhớ
khi không cần."""

from __future__ import annotations

from pathlib import Path
from typing import Callable, Iterator

from ..model import Batch
from . import fvdp, ipadict, oewn, tatoeba

Parser = Callable[[dict[str, Path], str], Iterator[Batch]]

PARSERS: dict[str, Parser] = {
    "oewn": oewn.parse,
    "fvdp": fvdp.parse,
    "tatoeba_en_vi": tatoeba.parse,
    "ipadict_en_us": lambda files, key: ipadict.parse(files, key, variety="en-US"),
    "ipadict_en_uk": lambda files, key: ipadict.parse(files, key, variety="en-GB"),
}
