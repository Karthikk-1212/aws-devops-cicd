from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.route("/")
def home():
    return jsonify({
        "message": "Hello! AWS DevOps CI/CD Pipeline is working!",
        "application": "Flask DevOps Demo",
        "version": os.getenv("APP_VERSION", "local")
    })

@app.route("/health")
def health():
    return jsonify({"status": "healthy"}), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
