import json
import os
import sys
import types
import unittest
from unittest.mock import MagicMock, patch

# Allow running unit tests even in environments without OpenCV/numpy/requests installed
for mod_name in ("cv2", "numpy", "requests"):
    if mod_name not in sys.modules:
        stub = types.ModuleType(mod_name)
        if mod_name == "cv2":
            stub.data = types.SimpleNamespace(haarcascades="/mock/haarcascades/")
            stub.CascadeClassifier = MagicMock()
            stub.IMREAD_COLOR = 1
            stub.IMWRITE_JPEG_QUALITY = 1
            stub.COLOR_BGR2GRAY = 6
        elif mod_name == "numpy":
            stub.ndarray = object
            stub.uint8 = int
        elif mod_name == "requests":
            stub.Session = MagicMock
            stub.RequestException = Exception
        sys.modules[mod_name] = stub

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import app as wsgi_app  # noqa: E402
import worker as pw  # noqa: E402


class TestPrivacyWorker(unittest.TestCase):
    def _make_worker(self, extra_env=None):
        env = {
            "WEB_URL": "",
            "CIVICSENSE_API_URL": "http://web:80",
            "PRIVACY_WORKER_API_KEY": "super-strong-test-worker-key-123456",
            "BLUR_KERNEL_SIZE": "50",
        }
        if extra_env:
            env.update(extra_env)

        mock_cascade = MagicMock()
        mock_cascade.empty.return_value = False

        with patch.dict(os.environ, env, clear=False), patch.object(
            pw.cv2, "CascadeClassifier", return_value=mock_cascade
        ), patch.object(pw.requests, "Session", return_value=MagicMock()):
            return pw.PrivacyWorker()

    def test_placeholder_worker_key_fails_closed(self):
        with patch.dict(
            os.environ,
            {"PRIVACY_WORKER_API_KEY": "replace-with-strong-worker-api-key"},
            clear=False,
        ):
            with self.assertRaises(RuntimeError):
                pw.PrivacyWorker()

    def test_vercel_web_url_binding_takes_precedence(self):
        w = self._make_worker(
            {
                "WEB_URL": "https://web-internal.vercel.internal/",
                "CIVICSENSE_API_URL": "http://web:80",
            }
        )
        self.assertEqual(w.api_base, "https://web-internal.vercel.internal")
        self.assertEqual(
            w._safe_media_url("uploads/reports/sample.jpg"),
            "https://web-internal.vercel.internal/uploads/reports/sample.jpg",
        )

    def test_blur_kernel_is_forced_odd(self):
        w = self._make_worker({"BLUR_KERNEL_SIZE": "50"})
        self.assertEqual(w.blur_kernel, 51)

    def test_safe_media_url_accepts_uploads_path(self):
        w = self._make_worker()
        self.assertEqual(
            w._safe_media_url("uploads/reports/20261214_abc.jpg"),
            "http://web:80/uploads/reports/20261214_abc.jpg",
        )

    def test_safe_media_url_rejects_traversal_and_outside_uploads(self):
        w = self._make_worker()
        for bad in (
            "../.env",
            "uploads/../../etc/passwd",
            "config/database.php",
            "",
        ):
            with self.assertRaises(ValueError):
                w._safe_media_url(bad)

    def test_process_batch_handles_no_faces_and_faces(self):
        w = self._make_worker()
        poll_resp = MagicMock()
        poll_resp.json.return_value = {
            "success": True,
            "data": {
                "images": [
                    {"id_laporan": 10, "media_path": "uploads/reports/a.jpg"},
                    {"id_laporan": 11, "media_path": "uploads/reports/b.jpg"},
                ]
            },
        }
        w.session.get.return_value = poll_resp

        fake_img = MagicMock()
        with patch.object(w, "_download_image", return_value=fake_img), patch.object(
            w,
            "_detect_and_blur_faces",
            side_effect=[(fake_img, 2), (fake_img, 0)],
        ), patch.object(w, "_upload_result") as mock_upload:
            count = w.process_batch()

        self.assertEqual(count, 2)
        self.assertEqual(mock_upload.call_count, 2)
        first_call = mock_upload.call_args_list[0].kwargs
        second_call = mock_upload.call_args_list[1].kwargs
        self.assertEqual(first_call["record_id"], 10)
        self.assertTrue(first_call["has_faces"])
        self.assertEqual(second_call["record_id"], 11)
        self.assertFalse(second_call["has_faces"])

    def test_wsgi_health_and_run_endpoints(self):
        def call_wsgi(method: str, path: str, headers=None):
            status_box = {}

            def start_response(status, resp_headers):
                status_box["status"] = status
                status_box["headers"] = resp_headers

            environ = {"REQUEST_METHOD": method, "PATH_INFO": path}
            if headers:
                environ.update(headers)
            chunks = list(wsgi_app.app(environ, start_response))
            body = json.loads(b"".join(chunks).decode("utf-8"))
            return status_box["status"], body

        env = {
            "WEB_URL": "https://web-internal.vercel.internal",
            "PRIVACY_WORKER_API_KEY": "super-strong-test-worker-key-123456",
        }
        with patch.dict(os.environ, env, clear=False):
            status, body = call_wsgi("GET", "/health")
            self.assertEqual(status, "200 OK")
            self.assertTrue(body["success"])
            self.assertTrue(body["web_binding_configured"])

            status, _ = call_wsgi("POST", "/run")
            self.assertEqual(status, "401 Unauthorized")

            mock_worker = MagicMock()
            mock_worker.process_batch.return_value = 3
            with patch.object(wsgi_app, "PrivacyWorker", return_value=mock_worker):
                status, body = call_wsgi(
                    "POST",
                    "/run",
                    {"HTTP_X_WORKER_KEY": "super-strong-test-worker-key-123456"},
                )
            self.assertEqual(status, "200 OK")
            self.assertEqual(body["processed"], 3)

            status, _ = call_wsgi("GET", "/unknown")
            self.assertEqual(status, "404 Not Found")


if __name__ == "__main__":
    unittest.main()
