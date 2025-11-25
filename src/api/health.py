# src/api/health.py
"""
Simple health check endpoint for LagSense project.
Responds to GET /health with a JSON payload.
"""
import http.server
import socketserver
import os

PORT = int(os.environ.get("HEALTH_PORT", 8080))

class HealthCheckHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"status": "healthy", "message": "LagSense container is running."}')
        else:
            self.send_response(404)
            self.end_headers()

if __name__ == "__main__":
    with socketserver.TCPServer(("", PORT), HealthCheckHandler) as httpd:
        print(f"✅ Health check server running on port {PORT}")
        httpd.serve_forever()
