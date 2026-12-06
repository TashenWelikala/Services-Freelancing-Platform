import os

from dotenv import load_dotenv
from flask_wtf.csrf import CSRFProtect
from flask import Flask, render_template

from auth import auth, role_required
from admin_users import admin_users
from admin_catalog import admin_catalog
from admin_profiles import admin_profiles

from project_management import (
    project_management,
    browse_projects
)

from proposal_management import proposal_management
from client_proposals import client_proposals
from assignment_management import assignment_management

from freelancer_management import (
    freelancer_management,
    browse_freelancers
)

from payment_management import payment_management
from review_management import review_management
from admin_reports import load_reports
from service_management import browse_services
from admin_projects import load_admin_projects
from client_management import client_management
from project_editing import project_editing


app = Flask(__name__)

load_dotenv()

app.config["SECRET_KEY"] = os.environ["SECRET_KEY"]
app.config["SESSION_COOKIE_HTTPONLY"] = True
app.config["SESSION_COOKIE_SAMESITE"] = "Lax"

csrf = CSRFProtect(app)

app.register_blueprint(auth)
app.register_blueprint(admin_users)
app.register_blueprint(admin_catalog)
app.register_blueprint(admin_profiles)
app.register_blueprint(project_management)
app.register_blueprint(proposal_management)
app.register_blueprint(client_proposals)
app.register_blueprint(assignment_management)
app.register_blueprint(freelancer_management)
app.register_blueprint(payment_management)
app.register_blueprint(review_management)
app.register_blueprint(client_management)
app.register_blueprint(project_editing)


@app.route("/")
def home():
    return render_template("index.html")


@app.route("/projects")
def projects():
    return browse_projects()


@app.route("/freelancers")
def freelancers():
    return browse_freelancers()


@app.route("/services")
def services():
    return browse_services()


@app.route("/reports")
@role_required("Admin")
def reports():
    return load_reports()


@app.route("/admin/projects")
@role_required("Admin")
def admin_projects():
    return load_admin_projects()


if __name__ == "__main__":
    app.run(debug=True)