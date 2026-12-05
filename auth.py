from decimal import Decimal, InvalidOperation
import pyodbc
from flask import Blueprint, render_template, request, redirect, url_for, flash
from werkzeug.security import generate_password_hash, check_password_hash
from db import get_connection

auth = Blueprint("auth", __name__)


@auth.route("/register", methods=["GET", "POST"])
def register():

    if request.method == "POST":

        full_name = request.form.get("full_name", "").strip()
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        role = request.form.get("role", "")

        if role not in ("Client", "Freelancer"):
            return "Invalid account type", 400

        if not full_name or not email or len(password) < 8:
            return "Invalid registration details", 400

        password_hash = generate_password_hash(password)

        # Client validation
        if role == "Client":

            client_type = request.form.get("client_type", "")

            if client_type not in ("Individual", "Organization"):
                return "Invalid client type", 400

        # Freelancer validation
        elif role == "Freelancer":

            profile_title = request.form.get("profile_title", "").strip()

            try:
                hourly_rate = Decimal(request.form.get("hourly_rate", ""))
            except InvalidOperation:
                return "Invalid hourly rate", 400

            if not profile_title or len(profile_title) > 150:
                return "Invalid professional title", 400

            if not hourly_rate.is_finite() or not (
                0 <= hourly_rate <= Decimal("99999999.99")
            ):
                return "Invalid hourly rate", 400

        connection = get_connection()

        try:
            cursor = connection.cursor()

            # Create user account
            cursor.execute("""
                INSERT INTO Users (Email, PasswordHash, Role)
                OUTPUT INSERTED.UserID
                VALUES (?, ?, ?)
            """, (email, password_hash, role))

            user_id = cursor.fetchone()[0]

            # Create client profile
            if role == "Client":

                cursor.execute("""
                    INSERT INTO Clients
                    (UserID, ClientName, ClientType)
                    VALUES (?, ?, ?)
                """, (user_id, full_name, client_type))

            # Create freelancer profile
            elif role == "Freelancer":

                cursor.execute("""
                    INSERT INTO Freelancers
                    (UserID, FullName, ProfileTitle, HourlyRate)
                    VALUES (?, ?, ?, ?)
                """, (user_id, full_name, profile_title, hourly_rate))

            connection.commit()

            return redirect(url_for("auth.login"))

        except pyodbc.IntegrityError:
            connection.rollback()
            return "Account already exists or invalid details.", 409

        except pyodbc.Error:
            connection.rollback()
            return "Database operation failed.", 500

        finally:
            connection.close()

    return render_template("register.html")


@auth.route("/login", methods=["GET"])
def login():
    return render_template("login.html")