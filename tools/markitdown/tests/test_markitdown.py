import os
import shutil
import subprocess
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(os.path.dirname(HERE), "markitdown.sh")

# Stands in for docker: prints one argument per line.
STUB = "#!/bin/sh\nprintf '%s\\n' \"$@\"\n"


class MarkitdownTest(unittest.TestCase):
    def setUp(self):
        self.dir = os.path.realpath(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.dir)
        self.bin = os.path.join(self.dir, "bin")
        os.mkdir(self.bin)
        stub = os.path.join(self.bin, "docker")
        with open(stub, "w") as handle:
            handle.write(STUB)
        os.chmod(stub, 0o755)

    def run_script(self, *args):
        env = dict(os.environ, PATH=self.bin + os.pathsep + os.environ["PATH"])
        done = subprocess.run(
            ["bash", SCRIPT] + list(args),
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, cwd=self.dir,
        )
        return done.returncode, done.stdout.decode().splitlines(), done.stderr.decode()

    def test_url_is_passed_unchanged_without_mount(self):
        for url in ("https://example.com/a?b=1&c=$HOME", "HTTP://example.com"):
            code, args, err = self.run_script(url)
            self.assertEqual(code, 0, err)
            self.assertEqual(args[-1], url)
            self.assertNotIn("-v", args)
            self.assertNotIn("none", args)

    def test_data_uri_has_no_network_or_mount(self):
        uri = "data:text/html;base64,PGgxPkhpPC9oMT4="
        code, args, err = self.run_script(uri)
        self.assertEqual(code, 0, err)
        self.assertEqual(args[-1], uri)
        self.assertIn("none", args)
        self.assertNotIn("-v", args)

    def test_local_file_is_mounted_read_only_without_network(self):
        with open(os.path.join(self.dir, "my file#1.txt"), "w") as handle:
            handle.write("hi")
        code, args, err = self.run_script("my file#1.txt")
        self.assertEqual(code, 0, err)
        self.assertEqual(args[-1], "file:///data/my%20file%231.txt")
        self.assertIn(self.dir + ":/data:ro", args)
        self.assertIn("none", args)

    def test_bad_input_never_reaches_docker(self):
        for source in ("file:///etc/hosts", "ftp://example.com/x", "missing.pdf", self.dir):
            code, args, err = self.run_script(source)
            self.assertEqual(code, 1, source)
            self.assertEqual(args, [], source)
            self.assertIn("Error", err)

    def test_no_argument_prints_usage(self):
        code, _, err = self.run_script()
        self.assertEqual(code, 1)
        self.assertIn("Usage", err)


if __name__ == "__main__":
    unittest.main()
