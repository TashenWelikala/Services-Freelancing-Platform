IF DB_ID('FreelanceDB') IS NULL
BEGIN
    CREATE DATABASE FreelanceDB;
END;
GO

USE FreelanceDB;
GO
CREATE TABLE Clients (
    ClientID INT IDENTITY(1,1) PRIMARY KEY,
    ClientName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(150) NOT NULL UNIQUE,
    Phone NVARCHAR(20),
    ClientType NVARCHAR(20) NOT NULL,
    CreatedDate DATETIME2 DEFAULT SYSDATETIME(),

    CHECK (ClientType IN ('Individual', 'Organization'))
);
GO
SELECT * FROM Clients;

CREATE TABLE Freelancers (
    FreelancerID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(150) NOT NULL UNIQUE,
    Phone NVARCHAR(20),
    ProfileTitle NVARCHAR(150) NOT NULL,
    Bio NVARCHAR(1000),
    HourlyRate DECIMAL(10,2) NOT NULL,
    JoinedDate DATETIME2 DEFAULT SYSDATETIME(),
    Status NVARCHAR(20) NOT NULL DEFAULT 'Active',

    CHECK (HourlyRate >= 0),
    CHECK (Status IN ('Active', 'Inactive'))
);
GO

CREATE TABLE Skills (
    SkillID INT IDENTITY(1,1) PRIMARY KEY,
    SkillName NVARCHAR(100) NOT NULL UNIQUE,
    Description NVARCHAR(500)
);
GO
CREATE TABLE Services(
    ServiceID INT IDENTITY(1,1) PRIMARY KEY,
    ServiceName NVARCHAR(100) NOT NULL UNIQUE,
    Description NVARCHAR(500)
);
GO
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

CREATE TABLE FreelancerSkills (
    FreelancerID INT NOT NULL,
    SkillID INT NOT NULL,
    ProficiencyLevel NVARCHAR(20) NOT NULL,
    YearsOfExperience INT DEFAULT 0,

    PRIMARY KEY (FreelancerID, SkillID),

    FOREIGN KEY (FreelancerID)
        REFERENCES Freelancers(FreelancerID),

    FOREIGN KEY (SkillID)
        REFERENCES Skills(SkillID),

    CHECK (ProficiencyLevel IN
        ('Beginner', 'Intermediate', 'Advanced', 'Expert')),

    CHECK (YearsOfExperience >= 0)
);
GO
CREATE TABLE FreelancerServices (
    FreelancerID INT NOT NULL,
    ServiceID INT NOT NULL,
    ServiceRate DECIMAL(10,2) NOT NULL,
    AvailabilityStatus NVARCHAR(20) NOT NULL DEFAULT 'Available',

    PRIMARY KEY (FreelancerID, ServiceID),

    FOREIGN KEY (FreelancerID)
        REFERENCES Freelancers(FreelancerID),

    FOREIGN KEY (ServiceID)
        REFERENCES Services(ServiceID),

    CHECK (ServiceRate >= 0),

    CHECK (AvailabilityStatus IN ('Available', 'Unavailable'))
);
GO
SELECT * FROM FreelancerServices;
CREATE TABLE Projects (
    ProjectID INT IDENTITY(1,1) PRIMARY KEY,
    ClientID INT NOT NULL,
    ServiceID INT NOT NULL,
    ProjectTitle NVARCHAR(150) NOT NULL,
    Description NVARCHAR(2000) NOT NULL,
    Budget DECIMAL(12,2) NOT NULL,
    PostedDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Deadline DATE NOT NULL,
    Status NVARCHAR(20) NOT NULL DEFAULT 'Open',

    FOREIGN KEY (ClientID)
        REFERENCES Clients(ClientID),

    FOREIGN KEY (ServiceID)
        REFERENCES Services(ServiceID),

    CHECK (Budget > 0),

    CHECK (Deadline >= CAST(PostedDate AS DATE)),

    CHECK (Status IN (
        'Open',
        'Assigned',
        'In Progress',
        'Completed',
        'Cancelled'
    ))
);
GO
CREATE TABLE ProjectRequirements (
    ProjectID INT NOT NULL,
    SkillID INT NOT NULL,
    RequiredLevel NVARCHAR(20) NOT NULL,
    Notes NVARCHAR(500),

    PRIMARY KEY (ProjectID, SkillID),

    FOREIGN KEY (ProjectID)
        REFERENCES Projects(ProjectID),

    FOREIGN KEY (SkillID)
        REFERENCES Skills(SkillID),

    CHECK (RequiredLevel IN (
        'Beginner',
        'Intermediate',
        'Advanced',
        'Expert'
    ))
);
GO
SELECT * FROM Projects;
SELECT * FROM ProjectRequirements;

CREATE TABLE Proposals (
    ProposalID INT IDENTITY(1,1) PRIMARY KEY,
    ProjectID INT NOT NULL,
    FreelancerID INT NOT NULL,
    BidAmount DECIMAL(12,2) NOT NULL,
    DeliveryDays INT NOT NULL,
    CoverLetter NVARCHAR(2000),
    ProposalDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    ProposalStatus NVARCHAR(20) NOT NULL DEFAULT 'Pending',

    FOREIGN KEY (ProjectID)
        REFERENCES Projects(ProjectID),

    FOREIGN KEY (FreelancerID)
        REFERENCES Freelancers(FreelancerID),

    UNIQUE (ProjectID, FreelancerID),

    CHECK (BidAmount > 0),

    CHECK (DeliveryDays > 0),

    CHECK (ProposalStatus IN (
        'Pending',
        'Accepted',
        'Rejected'
    ))
);
GO
CREATE TABLE Assignments (
    AssignmentID INT IDENTITY(1,1) PRIMARY KEY,
    ProposalID INT NOT NULL UNIQUE,
    StartDate DATE NOT NULL,
    EndDate DATE,
    AssignmentStatus NVARCHAR(20) NOT NULL DEFAULT 'Assigned',

    FOREIGN KEY (ProposalID)
        REFERENCES Proposals(ProposalID),

    CHECK (EndDate IS NULL OR EndDate >= StartDate),

    CHECK (AssignmentStatus IN (
        'Assigned',
        'In Progress',
        'Completed',
        'Cancelled'
    ))
);
GO

SELECT * FROM Proposals;
SELECT * FROM Assignments;
CREATE TABLE Payments (
    PaymentID INT IDENTITY(1,1) PRIMARY KEY,
    AssignmentID INT NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    PaymentDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PaymentMethod NVARCHAR(30) NOT NULL,
    PaymentStatus NVARCHAR(20) NOT NULL DEFAULT 'Pending',

    FOREIGN KEY (AssignmentID)
        REFERENCES Assignments(AssignmentID),

    CHECK (Amount > 0),

    CHECK (PaymentMethod IN (
        'Bank Transfer',
        'Credit Card',
        'Debit Card',
        'Cash'
    )),

    CHECK (PaymentStatus IN (
        'Pending',
        'Completed',
        'Failed'
    ))
);
GO
CREATE TABLE Reviews (
    ReviewID INT IDENTITY(1,1) PRIMARY KEY,
    AssignmentID INT NOT NULL,
    ReviewerRole NVARCHAR(20) NOT NULL,
    Rating INT NOT NULL,
    Comments NVARCHAR(1000),
    ReviewDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

    FOREIGN KEY (AssignmentID)
        REFERENCES Assignments(AssignmentID),

    UNIQUE (AssignmentID, ReviewerRole),

    CHECK (Rating BETWEEN 1 AND 5),

    CHECK (ReviewerRole IN (
        'Client',
        'Freelancer'
    ))
);
GO
CREATE TABLE Users (
    UserID INT IDENTITY(1,1) PRIMARY KEY,
    Email NVARCHAR(150) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    Role NVARCHAR(20) NOT NULL,
    IsActive BIT NOT NULL DEFAULT 1,
    CreatedDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

    CONSTRAINT CK_Users_Role CHECK (
        Role IN ('Admin', 'Client', 'Freelancer')
    )
);
GO
ALTER TABLE Clients
ADD UserID INT NOT NULL;
GO

ALTER TABLE Clients
ADD CONSTRAINT FK_Clients_Users
FOREIGN KEY (UserID) REFERENCES Users(UserID);
GO

ALTER TABLE Clients
ADD CONSTRAINT UQ_Clients_UserID UNIQUE (UserID);
GO

ALTER TABLE Freelancers
ADD UserID INT NOT NULL;
GO

ALTER TABLE Freelancers
ADD CONSTRAINT FK_Freelancers_Users
FOREIGN KEY (UserID) REFERENCES Users(UserID);
GO

ALTER TABLE Freelancers
ADD CONSTRAINT UQ_Freelancers_UserID UNIQUE (UserID);
GO

SELECT * FROM Users;
SELECT * FROM Clients;
SELECT * FROM Freelancers;

SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;