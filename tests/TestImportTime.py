"""Guard against import-time regressions.

jsonschema 4.0 -> 4.3 made `import tapipy` take 8+ seconds (see the jsonschema pin in
pyproject.toml). tapipy imports openapi_core lazily, but every client that loads specs
pays for it, so time both in a fresh interpreter. Thresholds are generous on purpose
(slow CI runners); the known-bad case was 8s+.
"""
import os
import subprocess
import sys
import time
import unittest

MAX_SECONDS = float(os.environ.get('TAPIPY_MAX_IMPORT_SECONDS', '5'))


def _import_seconds(stmt):
    start = time.perf_counter()
    subprocess.run([sys.executable, '-c', stmt], check=True)
    return time.perf_counter() - start


class TestImportTime(unittest.TestCase):
    def test_jsonschema_not_in_slow_range(self):
        from importlib.metadata import version
        major, minor = (int(x) for x in version('jsonschema').split('.')[:2])
        self.assertFalse(major == 4 and minor <= 3,
                         f'jsonschema {version("jsonschema")} is in the slow 4.0-4.3 range')

    def test_import_tapipy_tapis(self):
        _import_seconds('import tapipy.tapis')  # warm .pyc caches; time the second run
        secs = _import_seconds('import tapipy.tapis')
        self.assertLess(secs, MAX_SECONDS, f'import tapipy.tapis took {secs:.1f}s')

    def test_import_openapi_core_spec(self):
        _import_seconds('from openapi_core import Spec')
        secs = _import_seconds('import tapipy.tapis; from openapi_core import Spec')
        self.assertLess(secs, MAX_SECONDS, f'import tapipy.tapis + openapi_core took {secs:.1f}s')


if __name__ == '__main__':
    unittest.main()
