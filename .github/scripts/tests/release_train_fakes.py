import copy
import io
import sys
import zipfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO_ROOT / "mobile" / "scripts"))

from release_train.ledger import LedgerError


def write_android_bundle(path, *, omit=None, replace=None):
    """A minimal Play bundle with synthetic ELF headers for the three phone targets."""
    with zipfile.ZipFile(path, "w") as bundle:
        for abi, width, machine in (
            ("armeabi-v7a", 1, 40), ("arm64-v8a", 2, 183), ("x86_64", 2, 62),
        ):
            header = b"\x7fELF" + bytes([width, 1, 1]) + bytes(9) + bytes([3, 0, machine, 0])
            for library in ("libflutter.so", "libapp.so"):
                name = f"base/lib/{abi}/{library}"
                if name != omit:
                    bundle.writestr(name, (replace or {}).get(name, header + bytes(32 if width == 1 else 44)))


def android_bundle_bytes(**kwargs):
    stream = io.BytesIO()
    write_android_bundle(stream, **kwargs)
    return stream.getvalue()


def unsupported_android_bundle():
    data = bytearray(android_bundle_bytes())
    # The first central directory entry requires an unknown extractor version.
    data[data.index(b"PK\x01\x02") + 6] = 255
    return bytes(data)


class MemoryLedgerStore:
    """In-memory LedgerStore that records creates in order."""

    def __init__(self, files=None):
        self.files = copy.deepcopy(files or {})
        self.creates = []

    def paths(self, *, refresh=False):
        return frozenset(self.files)

    def read_json(self, path):
        if path not in self.files:
            raise LedgerError(f"missing ledger path: {path}")
        return copy.deepcopy(self.files[path])

    def create_json(self, path, record, message):
        if path in self.files:
            return False
        self.files[path] = copy.deepcopy(record)
        self.creates.append(path)
        return True


TRANSLATED_SEARCH_NOTES = {
    'en-US': 'Search for a friend.', 'es-419': 'Busca a un amigo.',
    'pt-BR': 'Procure por um amigo.', 'fr-FR': 'Recherchez un ami.',
    'de-DE': 'Suche nach einem Freund.', 'it-IT': 'Cerca un amico.',
    'nl-NL': 'Zoek een vriend.', 'pl-PL': 'Wyszukaj znajomego.',
    'sv-SE': 'Sök efter en vän.', 'ro': 'Caută un prieten.',
    'bg': 'Потърси приятел.', 'tr-TR': 'Bir arkadaşını ara.',
    'ar': 'ابحث عن صديق.', 'ur': 'کسی دوست کو تلاش کریں۔',
    'ja-JP': '友だちを検索してみてください。', 'ko-KR': '친구를 검색해 보세요.',
    'zh-CN': '搜索一位朋友。', 'vi': 'Tìm một người bạn.',
    'id': 'Cari seorang teman.', 'ms': 'Cari seorang rakan.',
    'fil': 'Maghanap ng kaibigan.', 'am': 'ጓደኛዎን ይፈልጉ።',
    'te-IN': 'ఒక స్నేహితుని కోసం వెతకండి.',
}


def release_notes_bundle(platform='ios', source='a' * 40):
    languages = ('en-US', 'es-419', 'pt-BR', 'fr-FR', 'de-DE', 'it-IT', 'nl-NL', 'pl-PL', 'sv-SE', 'ro', 'bg', 'tr-TR', 'ar', 'ur', 'ja-JP', 'ko-KR', 'zh-CN', 'vi', 'id', 'ms', 'fil', 'am', 'te-IN')
    return {
        'schema': 1, 'platform': platform, 'source_sha': source,
        'baseline': {'version': '1.0.30', 'sha': 'b' * 40},
        'locales': ['en-US'] if platform in {'ios', 'macos'} else [],
        'testflight': [{'language': 'en-US', 'text': 'Try recording a loop.'}] if platform in {'ios', 'macos'} else [],
        'app_store': [{'language': 'en-US', 'text': 'Videos load more smoothly.'}] if platform in {'ios', 'macos'} else [],
        'google_play': [{'language': language, 'text': TRANSLATED_SEARCH_NOTES[language]} for language in languages] if platform == 'android' else [],
        'changes': [], 'policy_sha256': 'c' * 64,
    }
