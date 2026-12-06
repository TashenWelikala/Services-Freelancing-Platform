USE FreelanceDB;
GO


-- FUNCTION 01: FREELANCER AVERAGE RATING


CREATE OR ALTER FUNCTION dbo.fn_FreelancerAverageRating
(
    @FreelancerID INT
)
RETURNS DECIMAL(4, 2)
AS
BEGIN

    DECLARE @AverageRating DECIMAL(4, 2);

    SELECT
        @AverageRating = AVG(
            CAST(r.Rating AS DECIMAL(4, 2))
        )

    FROM Reviews r

    INNER JOIN Assignments a
        ON r.AssignmentID = a.AssignmentID

    INNER JOIN Proposals pr
        ON a.ProposalID = pr.ProposalID

    INNER JOIN Projects p
        ON pr.ProjectID = p.ProjectID

    WHERE pr.FreelancerID = @FreelancerID
      AND r.ReviewerRole = 'Client'
      AND a.AssignmentStatus = 'Completed'
      AND pr.ProposalStatus = 'Accepted'
      AND p.Status = 'Completed';

    RETURN @AverageRating;

END;
GO



-- FUNCTION 02: FREELANCER TOTAL EARNINGS


CREATE OR ALTER FUNCTION dbo.fn_FreelancerTotalEarnings
(
    @FreelancerID INT
)
RETURNS DECIMAL(38, 2)
AS
BEGIN

    DECLARE @TotalEarnings DECIMAL(38, 2);

    SELECT
        @TotalEarnings = COALESCE(SUM(pay.Amount), 0)

    FROM Payments pay

    INNER JOIN Assignments a
        ON pay.AssignmentID = a.AssignmentID

    INNER JOIN Proposals pr
        ON a.ProposalID = pr.ProposalID

    INNER JOIN Projects p
        ON pr.ProjectID = p.ProjectID

    WHERE pr.FreelancerID = @FreelancerID
      AND pay.PaymentStatus = 'Completed'
      AND a.AssignmentStatus = 'Completed'
      AND pr.ProposalStatus = 'Accepted'
      AND p.Status = 'Completed';

    RETURN @TotalEarnings;

END;
GO