import os
import unittest
from unittest.mock import patch

import server


class TestStarterApp(unittest.TestCase):
    def test_defaults(self):
        with patch.dict(os.environ, {}, clear=True):
            payload = server.build_payload()
        self.assertEqual(payload["service"], "starter-app")
        self.assertEqual(payload["env"], "dev")
        self.assertFalse(payload["secret_configured"])

    def test_env_and_secret_detection(self):
        env = {"GREETING": "hi", "APP_ENV": "prod", "APP_SECRET": "top-secret"}
        with patch.dict(os.environ, env, clear=True):
            payload = server.build_payload()
        self.assertEqual(payload["greeting"], "hi")
        self.assertEqual(payload["env"], "prod")
        self.assertTrue(payload["secret_configured"])
        self.assertNotIn("top-secret", str(payload))


if __name__ == "__main__":
    unittest.main()
