import os
import pyodbc
import pytest


pytestmark = pytest.mark.sqlserver


def _assert_not_live_database(database_name):
    if database_name.casefold() == "freelancedb":
        raise ValueError("Refusing a test database target named FreelanceDB.")


def _database_from_connection_string(connection_string):
    database_values = []
    for segment in connection_string.split(";"):
        if "=" not in segment:
            continue
        key, value = segment.split("=", 1)
        if key.strip().casefold() in {"database", "initial catalog"}:
            value = value.strip()
            if len(value) >= 2 and value[0] == "{" and value[-1] == "}":
                value = value[1:-1].replace("}}", "}")
            database_values.append(value.strip())
    if len(database_values) != 1:
        raise ValueError(
            "The SQL Server test connection string must specify exactly one "
            "Database or Initial Catalog value."
        )
    return database_values[0]


@pytest.fixture(scope="module")
def disposable_sql_connection():
    connection_string = os.getenv("TEST_SQLSERVER_CONNECTION_STRING", "").strip()
    configured_database = os.getenv("TEST_SQLSERVER_DATABASE", "").strip()
    disposable_ack = os.getenv("TEST_SQLSERVER_DISPOSABLE", "").strip().casefold()

    if not (connection_string or configured_database or disposable_ack):
        pytest.skip("No explicitly configured disposable SQL Server test database.")
    if not connection_string or not configured_database or disposable_ack != "yes":
        pytest.fail(
            "SQL Server integration requires TEST_SQLSERVER_CONNECTION_STRING, "
            "TEST_SQLSERVER_DATABASE, and TEST_SQLSERVER_DISPOSABLE=yes."
        )
    try:
        _assert_not_live_database(configured_database)
    except ValueError as error:
        pytest.fail(str(error))

    try:
        connection_database = _database_from_connection_string(connection_string)
    except ValueError as error:
        pytest.fail(str(error))
    try:
        _assert_not_live_database(connection_database)
    except ValueError as error:
        pytest.fail(str(error))
    if connection_database.casefold() != configured_database.casefold():
        pytest.fail(
            "TEST_SQLSERVER_DATABASE must match the database named in the "
            "connection string."
        )

    connection = pyodbc.connect(connection_string, timeout=5)
    try:
        cursor = connection.cursor()
        cursor.execute("SELECT DB_NAME()")
        actual_database = cursor.fetchone()[0]
        try:
            _assert_not_live_database(actual_database)
        except ValueError as error:
            pytest.fail(str(error))
        if actual_database.casefold() != configured_database.casefold():
            pytest.fail(
                "The connected SQL Server database does not match "
                "TEST_SQLSERVER_DATABASE."
            )
        yield cursor
    finally:
        connection.close()


def test_disposable_database_has_expected_schema_and_advanced_objects(
    disposable_sql_connection,
):
    cursor = disposable_sql_connection
    cursor.execute(
        """
        SELECT name
        FROM sys.tables
        WHERE schema_id = SCHEMA_ID('dbo') AND is_ms_shipped = 0
        """
    )
    tables = {record[0] for record in cursor.fetchall()}
    expected_tables = {
        "Users", "Clients", "Freelancers", "Skills", "Services",
        "FreelancerSkills", "FreelancerServices", "Projects",
        "ProjectRequirements", "Proposals", "Assignments", "Payments", "Reviews",
    }
    assert tables == expected_tables

    cursor.execute(
        """
        SELECT name, type
        FROM sys.objects
        WHERE schema_id = SCHEMA_ID('dbo')
          AND name IN (
            'vw_FreelancerPerformance', 'vw_ProjectOverview',
            'fn_FreelancerAverageRating', 'fn_FreelancerTotalEarnings',
            'sp_AcceptProposal', 'sp_RecordPayment'
          )
        """
    )
    objects = {name: object_type for name, object_type in cursor.fetchall()}
    assert objects == {
        "vw_FreelancerPerformance": "V",
        "vw_ProjectOverview": "V",
        "fn_FreelancerAverageRating": "FN",
        "fn_FreelancerTotalEarnings": "FN",
        "sp_AcceptProposal": "P",
        "sp_RecordPayment": "P",
    }

    cursor.execute(
        """
        SELECT name
        FROM sys.triggers
        WHERE parent_id IN (OBJECT_ID('dbo.Payments'), OBJECT_ID('dbo.Reviews'))
        """
    )
    assert {record[0] for record in cursor.fetchall()} == {
        "trg_ValidatePayment", "trg_ValidateReview"
    }

    cursor.execute(
        """
        SELECT name
        FROM sys.indexes
        WHERE object_id IN (OBJECT_ID('dbo.Payments'), OBJECT_ID('dbo.Proposals'))
          AND name IN ('UX_Payments_AssignmentID', 'UX_Proposals_AcceptedProject')
        """
    )
    assert {record[0] for record in cursor.fetchall()} == {
        "UX_Payments_AssignmentID", "UX_Proposals_AcceptedProject"
    }


def test_connection_string_guard_rejects_live_database_target():
    assert _database_from_connection_string("Server=localhost;Database=TestDB;") == "TestDB"
    with pytest.raises(ValueError, match="FreelanceDB"):
        _assert_not_live_database("FreelanceDB")
