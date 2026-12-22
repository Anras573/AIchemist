import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(os.path.dirname(HERE), "version-check.sh")


class VersionCheckTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp)

    def manifest(self, name, version):
        path = Path(self.tmp, name, ".claude-plugin", "plugin.json")
        path.parent.mkdir(parents=True)
        path.write_text('{\n  "name": "aichemist",\n  "version": "%s"\n}\n' % version)
        return path

    def check(self, installed, latest, extra_env=None):
        self.manifest("installed", installed)
        url = (self.manifest("latest", latest).as_uri() if latest is not None
               else Path(self.tmp, "missing").as_uri())
        env = dict(os.environ)
        env.pop("AICHEMIST_VERSION_CHECK_SKIP", None)
        env.update({"CLAUDE_PLUGIN_ROOT": os.path.join(self.tmp, "installed"),
                    "AICHEMIST_VERSION_URL": url})
        env.update(extra_env or {})
        r = subprocess.run(["bash", SCRIPT], stdout=subprocess.PIPE,
                           stderr=subprocess.PIPE, universal_newlines=True, env=env)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def test_outdated(self):
        message = json.loads(self.check("3.9.0", "3.10.0"))["systemMessage"]
        self.assertIn("3.10.0 is available (installed: 3.9.0)", message)

    def test_current_is_silent(self):
        self.assertEqual(self.check("3.16.3", "3.16.3"), "")

    def test_ahead_is_silent(self):
        self.assertEqual(self.check("4.0.0", "3.16.3"), "")

    def test_unreachable_is_silent(self):
        self.assertEqual(self.check("3.16.3", None), "")

    def test_malformed_version_is_silent(self):
        self.assertEqual(self.check("3.16.3", "9.9.9-$(id)"), "")

    def test_skip(self):
        self.assertEqual(self.check("1.0.0", "2.0.0", {"AICHEMIST_VERSION_CHECK_SKIP": "1"}), "")
