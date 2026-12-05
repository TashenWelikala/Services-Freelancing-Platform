from flask import Blueprint, render_template, request
from werkzeug.security import generate_password_hash, check_password_hash
from db import get_connection

auth = Blueprint("auth", __name__)


@auth.route("/register", methods=["GET"])
def register():
    return render_template("register.html")


@auth.route("/login", methods=["GET"])
def login():
    return render_template("login.html")