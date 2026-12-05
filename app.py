from auth import auth
import os
from dotenv import load_dotenv
from flask_wtf.csrf import CSRFProtect
from flask import Flask, render_template

app = Flask(__name__)
load_dotenv()

app.config["SECRET_KEY"] = os.environ["SECRET_KEY"]
app.config["SESSION_COOKIE_HTTPONLY"] = True
app.config["SESSION_COOKIE_SAMESITE"] = "Lax"

csrf = CSRFProtect(app)
app.register_blueprint(auth)


# Homepage
@app.route("/")
def home():
    return render_template("index.html")


# Projects page
@app.route("/projects")
def projects():
    return render_template("projects.html")


# Freelancers page
@app.route("/freelancers")
def freelancers():
    return render_template("freelancers.html")


# Services page
@app.route("/services")
def services():
    return render_template("services.html")


# Start Flask server
@app.route("/reports")
def reports():
    return render_template("reports.html")


if __name__ == "__main__":
    app.run(debug=True)