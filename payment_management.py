import pyodbc

from flask import (
    Blueprint,
    render_template,
    request,
    redirect,
    url_for,
    session,
    flash,
    abort
)

from auth import role_required
from db import get_connection


payment_management = Blueprint(
    "payment_management", __name__
)


PAYMENT_METHODS = (
    "Bank Transfer",
    "Credit Card",
    "Debit Card",
    "Cash"
)


# ==========================================
# VIEW PAYMENTS
# ==========================================

@payment_management.route("/payments")
@role_required("Client", "Freelancer")
def payments():

    connection = None
    role = session["role"]
    user_id = session["user_id"]

    try:

        connection = get_connection()
        cursor = connection.cursor()

        query = """
            SELECT
                a.AssignmentID,
                p.ProjectTitle,
                c.ClientName,
                f.FullName AS FreelancerName,
                pr.BidAmount,
                pay.PaymentID,
                pay.Amount,
                pay.PaymentMethod,
                pay.PaymentDate,
                pay.PaymentStatus

            FROM Assignments a

            INNER JOIN Proposals pr
                ON a.ProposalID = pr.ProposalID

            INNER JOIN Projects p
                ON pr.ProjectID = p.ProjectID

            INNER JOIN Clients c
                ON p.ClientID = c.ClientID

            INNER JOIN Freelancers f
                ON pr.FreelancerID = f.FreelancerID

            LEFT JOIN Payments pay
                ON a.AssignmentID = pay.AssignmentID

            WHERE a.AssignmentStatus = 'Completed'
        """

        if role == "Client":

            query += " AND c.UserID = ?"

        else:

            query += " AND f.UserID = ?"

        query += " ORDER BY a.AssignmentID DESC"

        cursor.execute(query, (user_id,))

        records = cursor.fetchall()

        total_paid = sum(
            record.Amount
            for record in records
            if record.PaymentStatus == "Completed"
        )

        total_unpaid = sum(
            record.BidAmount
            for record in records
            if record.PaymentID is None
        )

        return render_template(
            "payments.html",
            payments=records,
            role=role,
            total_paid=total_paid,
            total_unpaid=total_unpaid,
            payment_methods=PAYMENT_METHODS
        )

    except pyodbc.Error:

        return "Unable to load payments.", 500

    finally:

        if connection is not None:
            connection.close()


# ==========================================
# RECORD PAYMENT
# ==========================================

@payment_management.route(
    "/payments/<int:assignment_id>/record",
    methods=["POST"]
)
@role_required("Client")
def record_payment(assignment_id):

    payment_method = request.form.get(
        "payment_method", ""
    )

    if payment_method not in PAYMENT_METHODS:
        abort(400)

    connection = None

    try:

        connection = get_connection()
        cursor = connection.cursor()

        # CHECK ASSIGNMENT OWNERSHIP

        cursor.execute("""
            SELECT
                a.AssignmentID,
                a.AssignmentStatus,
                p.Status AS ProjectStatus,
                pr.ProposalStatus,
                pr.BidAmount

            FROM Assignments a WITH (UPDLOCK, HOLDLOCK)

            INNER JOIN Proposals pr
                ON a.ProposalID = pr.ProposalID

            INNER JOIN Projects p
                ON pr.ProjectID = p.ProjectID

            INNER JOIN Clients c
                ON p.ClientID = c.ClientID

            WHERE a.AssignmentID = ?
              AND c.UserID = ?

        """, (
            assignment_id,
            session["user_id"]
        ))

        assignment = cursor.fetchone()

        if not assignment:
            abort(404)

        # CHECK PROJECT COMPLETION

        if (
            assignment.AssignmentStatus != "Completed"
            or assignment.ProjectStatus != "Completed"
            or assignment.ProposalStatus != "Accepted"
        ):

            flash("The project must be completed first.")

            return redirect(url_for(
                "payment_management.payments"
            ))

        # PREVENT DUPLICATE PAYMENTS

        cursor.execute("""
            SELECT PaymentID
            FROM Payments
            WHERE AssignmentID = ?
        """, (assignment_id,))

        if cursor.fetchone():

            flash("A payment has already been recorded.")

            return redirect(url_for(
                "payment_management.payments"
            ))

        # RECORD AGREED PAYMENT AMOUNT

        cursor.execute("""
            INSERT INTO Payments
            (
                AssignmentID,
                Amount,
                PaymentMethod,
                PaymentStatus
            )
            VALUES (?, ?, ?, 'Completed')
        """, (
            assignment_id,
            assignment.BidAmount,
            payment_method
        ))

        connection.commit()

        flash("Demonstration payment recorded successfully.")

        return redirect(url_for(
            "payment_management.payments"
        ))

    except pyodbc.Error:

        if connection is not None:
            connection.rollback()

        return "Unable to record payment.", 500

    finally:

        if connection is not None:
            connection.close()