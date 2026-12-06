USE FreelanceDB;
GO


-- TRIGGER 01: VALIDATE PAYMENTS


CREATE OR ALTER TRIGGER dbo.trg_ValidatePayment
ON dbo.Payments
AFTER INSERT, UPDATE
AS
BEGIN

    SET NOCOUNT ON;

    -- Check whether the assignment is completed

    IF EXISTS
    (
        SELECT 1
        FROM inserted i

        INNER JOIN Assignments a
            ON i.AssignmentID = a.AssignmentID

        INNER JOIN Proposals pr
            ON a.ProposalID = pr.ProposalID

        INNER JOIN Projects p
            ON pr.ProjectID = p.ProjectID

        WHERE a.AssignmentStatus <> 'Completed'
           OR p.Status <> 'Completed'
           OR pr.ProposalStatus <> 'Accepted'
    )
    BEGIN

        THROW 51001,
        'Payment is only allowed for completed assignments.',
        1;

    END;

    -- Check whether payment matches the agreed bid

    IF EXISTS
    (
        SELECT 1
        FROM inserted i

        INNER JOIN Assignments a
            ON i.AssignmentID = a.AssignmentID

        INNER JOIN Proposals pr
            ON a.ProposalID = pr.ProposalID

        WHERE i.Amount <> pr.BidAmount
    )
    BEGIN

        THROW 51002,
        'Payment amount must match the accepted proposal amount.',
        1;

    END;

END;
GO



-- TRIGGER 02: VALIDATE REVIEWS


CREATE OR ALTER TRIGGER dbo.trg_ValidateReview
ON dbo.Reviews
AFTER INSERT, UPDATE
AS
BEGIN

    SET NOCOUNT ON;

    -- Check whether the assignment is completed

    IF EXISTS
    (
        SELECT 1
        FROM inserted i

        INNER JOIN Assignments a
            ON i.AssignmentID = a.AssignmentID

        INNER JOIN Proposals pr
            ON a.ProposalID = pr.ProposalID

        INNER JOIN Projects p
            ON pr.ProjectID = p.ProjectID

        WHERE a.AssignmentStatus <> 'Completed'
           OR p.Status <> 'Completed'
           OR pr.ProposalStatus <> 'Accepted'
    )
    BEGIN

        THROW 51003,
        'Reviews are only allowed for completed assignments.',
        1;

    END;

END;
GO