import json
import os

from dotenv import load_dotenv
from flask import Flask, jsonify, request
from pymongo import MongoClient

# MONGO_URI and DB_NAME come from the environment (or a local .env file)
load_dotenv()

app = Flask(__name__)
app.json.sort_keys = False

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_FILE = os.path.join(BASE_DIR, "data.json")

MONGO_URI = os.getenv("MONGO_URI")
DB_NAME = os.getenv("DB_NAME", "flask_assignment")


def get_collection():
    if not MONGO_URI:
        raise RuntimeError("MONGO_URI is not set")
    client = MongoClient(MONGO_URI, serverSelectionTimeoutMS=5000)
    return client[DB_NAME]["submissions"]


@app.route("/")
def home():
    return jsonify({"service": "flask-backend", "status": "running"})


@app.route("/api")
def api():
    # read the list from data.json and send it back as JSON
    with open(DATA_FILE, "r") as file:
        data = json.load(file)
    return jsonify(data)


@app.route("/submit", methods=["POST"])
def submit():
    name = request.form.get("name", "").strip()
    email = request.form.get("email", "").strip()

    if not name or not email:
        return jsonify({"status": "error", "message": "Name and email are required"}), 400

    try:
        result = get_collection().insert_one({"name": name, "email": email})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500

    return jsonify({"status": "success", "message": "Data submitted successfully",
                    "id": str(result.inserted_id)})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
