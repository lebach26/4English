#!/bin/zsh
# Mã hoá vocab.db (SQLite thường) thành vocab_encrypted.db (SQLCipher).
#
# Dùng SQLCipher mặc định (AES-256, cipher_compatibility 4).
# Khoá truyền qua tham số 1; nếu trống, dùng khoá mặc định (CHỈ để test).
#
# CÁCH DÙNG:
#   ./encrypt_db.sh "your-secret-key"
set -e

HERE="${0:A:h}"
SRC="$HERE/vocab.db"
OUT="$HERE/vocab_encrypted.db"
KEY="${1:-4English_vocab_2024_secret_key}"

if [[ ! -f "$SRC" ]]; then
  echo "Khong tim thay $SRC" >&2
  exit 1
fi

rm -f "$OUT"

# ATTACH DB mã hoá rồi export toàn bộ sang nó bằng sqlcipher_export.
sqlcipher "$SRC" <<SQL
ATTACH DATABASE '$OUT' AS enc KEY '$KEY';
SELECT sqlcipher_export('enc');
DETACH DATABASE enc;
SQL

echo "Da tao: $OUT"
ls -la "$OUT"

# Kiem chung: mo lai bang dung key -> dem so dong.
echo "Kiem chung mo bang key:"
sqlcipher "$OUT" <<SQL
PRAGMA key = '$KEY';
SELECT 'rows=' || COUNT(*) FROM vocabulary;
SQL

# Kiem chung: mo KHONG key -> phai that bai (file da ma hoa).
echo "Kiem chung mo KHONG key (phai bao loi 'not a database'):"
sqlcipher "$OUT" "SELECT COUNT(*) FROM vocabulary;" 2>&1 | head -1 || true
