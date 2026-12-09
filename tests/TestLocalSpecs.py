"""Offline: every bundled tapipy/resources/*.yml must load as a local: spec.

Regression guard for Python 3.12+, where openapi_core 0.16's
Spec.from_file_path (jsonschema_spec 0.1.x) fails on every file.
unpickle_and_create_specs only prints on failure, so check the result.
"""
import glob
import os
import unittest

import tapipy
from tapipy.tapis import unpickle_and_create_specs

RESOURCE_DIR = os.path.join(os.path.dirname(tapipy.__file__), 'resources')


class TestLocalSpecs(unittest.TestCase):
    def test_all_local_resources_load(self):
        paths = sorted(glob.glob(os.path.join(RESOURCE_DIR, 'openapi_v3-*.yml')))
        self.assertTrue(paths, f'no specs found in {RESOURCE_DIR}')
        resources = {
            os.path.basename(p)[len('openapi_v3-'):-len('.yml')]: f'local:{p}'
            for p in paths
        }
        specs, _ = unpickle_and_create_specs(resources, spec_dir='/nonexistent')
        self.assertEqual(sorted(resources), sorted(specs), 'some local specs failed to load')
        for name, spec in specs.items():
            self.assertIn('paths', spec, name)


if __name__ == '__main__':
    unittest.main()
