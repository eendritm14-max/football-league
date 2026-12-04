/* =====================================================================
   Football League Management System - 01_schema.sql
   Creates the FootballLeague database with all tables and named
   constraints. Safe to run again: it drops the database first.
   Target: Microsoft SQL Server 2016 SP1 or newer (T-SQL)
   ===================================================================== */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE master;
GO

IF DB_ID(N'FootballLeague') IS NOT NULL
BEGIN
    ALTER DATABASE FootballLeague SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FootballLeague;
END
GO

CREATE DATABASE FootballLeague;
GO

USE FootballLeague;
GO

/* ---------- Lookup: playing positions ---------- */
CREATE TABLE dbo.Positions (
    PositionId   INT IDENTITY(1,1) NOT NULL,
    Code         CHAR(2)       NOT NULL,
    Name         NVARCHAR(30)  NOT NULL,
    CONSTRAINT PK_Positions      PRIMARY KEY (PositionId),
    CONSTRAINT UQ_Positions_Code UNIQUE (Code),
    CONSTRAINT UQ_Positions_Name UNIQUE (Name)
);

/* ---------- Seasons ---------- */
CREATE TABLE dbo.Seasons (
    SeasonId     INT IDENTITY(1,1) NOT NULL,
    Name         NVARCHAR(9)   NOT NULL,          -- e.g. 2026/27
    StartDate    DATE          NOT NULL,
    EndDate      DATE          NOT NULL,
    IsCurrent    BIT           NOT NULL CONSTRAINT DF_Seasons_IsCurrent DEFAULT (0),
    CONSTRAINT PK_Seasons       PRIMARY KEY (SeasonId),
    CONSTRAINT UQ_Seasons_Name  UNIQUE (Name),
    CONSTRAINT CK_Seasons_Dates CHECK (EndDate > StartDate)
);

-- Only one season can be the current one
CREATE UNIQUE INDEX UX_Seasons_OneCurrent ON dbo.Seasons (IsCurrent) WHERE IsCurrent = 1;

/* ---------- Stadiums ---------- */
CREATE TABLE dbo.Stadiums (
    StadiumId    INT IDENTITY(1,1) NOT NULL,
    Name         NVARCHAR(100) NOT NULL,
    City         NVARCHAR(60)  NOT NULL,
    Capacity     INT           NOT NULL,
    CONSTRAINT PK_Stadiums          PRIMARY KEY (StadiumId),
    CONSTRAINT UQ_Stadiums_Name     UNIQUE (Name),
    CONSTRAINT CK_Stadiums_Capacity CHECK (Capacity > 0)
);

/* ---------- Teams (clubs) ---------- */
CREATE TABLE dbo.Teams (
    TeamId       INT IDENTITY(1,1) NOT NULL,
    Name         NVARCHAR(100) NOT NULL,
    ShortName    CHAR(3)       NOT NULL,
    City         NVARCHAR(60)  NOT NULL,
    FoundedYear  SMALLINT      NOT NULL,
    StadiumId    INT           NOT NULL,
    IsActive     BIT           NOT NULL CONSTRAINT DF_Teams_IsActive DEFAULT (1),
    CONSTRAINT PK_Teams             PRIMARY KEY (TeamId),
    CONSTRAINT UQ_Teams_Name        UNIQUE (Name),
    CONSTRAINT UQ_Teams_ShortName   UNIQUE (ShortName),
    CONSTRAINT CK_Teams_FoundedYear CHECK (FoundedYear BETWEEN 1850 AND 2100),
    CONSTRAINT FK_Teams_Stadiums    FOREIGN KEY (StadiumId) REFERENCES dbo.Stadiums (StadiumId)
);

/* ---------- SeasonTeams: which teams play in which season (many-to-many) ---------- */
CREATE TABLE dbo.SeasonTeams (
    SeasonId     INT NOT NULL,
    TeamId       INT NOT NULL,
    CONSTRAINT PK_SeasonTeams         PRIMARY KEY (SeasonId, TeamId),
    CONSTRAINT FK_SeasonTeams_Seasons FOREIGN KEY (SeasonId) REFERENCES dbo.Seasons (SeasonId),
    CONSTRAINT FK_SeasonTeams_Teams   FOREIGN KEY (TeamId)   REFERENCES dbo.Teams (TeamId)
);

/* ---------- Players ---------- */
CREATE TABLE dbo.Players (
    PlayerId     INT IDENTITY(1,1) NOT NULL,
    FirstName    NVARCHAR(50)  NOT NULL,
    LastName     NVARCHAR(50)  NOT NULL,
    DateOfBirth  DATE          NOT NULL,
    Nationality  NVARCHAR(50)  NOT NULL CONSTRAINT DF_Players_Nationality DEFAULT (N'Kosovo'),
    PositionId   INT           NOT NULL,
    IsActive     BIT           NOT NULL CONSTRAINT DF_Players_IsActive DEFAULT (1),
    CONSTRAINT PK_Players           PRIMARY KEY (PlayerId),
    CONSTRAINT CK_Players_BirthDate CHECK (DateOfBirth BETWEEN '1960-01-01' AND '2012-12-31'),
    CONSTRAINT FK_Players_Positions FOREIGN KEY (PositionId) REFERENCES dbo.Positions (PositionId)
);

/* ---------- PlayerRegistrations: a player's squad registration with a team for a season
              (junction between Players, Teams and Seasons) ---------- */
CREATE TABLE dbo.PlayerRegistrations (
    RegistrationId INT IDENTITY(1,1) NOT NULL,
    PlayerId       INT      NOT NULL,
    TeamId         INT      NOT NULL,
    SeasonId       INT      NOT NULL,
    ShirtNumber    TINYINT  NOT NULL,
    RegisteredOn   DATE     NOT NULL CONSTRAINT DF_PlayerRegistrations_RegisteredOn DEFAULT (CAST(GETDATE() AS DATE)),
    IsActive       BIT      NOT NULL CONSTRAINT DF_PlayerRegistrations_IsActive DEFAULT (1),
    CONSTRAINT PK_PlayerRegistrations         PRIMARY KEY (RegistrationId),
    CONSTRAINT CK_PlayerRegistrations_Shirt   CHECK (ShirtNumber BETWEEN 1 AND 99),
    CONSTRAINT FK_PlayerRegistrations_Players FOREIGN KEY (PlayerId) REFERENCES dbo.Players (PlayerId),
    CONSTRAINT FK_PlayerRegistrations_Teams   FOREIGN KEY (TeamId)   REFERENCES dbo.Teams (TeamId),
    CONSTRAINT FK_PlayerRegistrations_Seasons FOREIGN KEY (SeasonId) REFERENCES dbo.Seasons (SeasonId)
);

-- A player can have only one active registration per season
CREATE UNIQUE INDEX UX_PlayerRegistrations_ActivePlayer
    ON dbo.PlayerRegistrations (PlayerId, SeasonId) WHERE IsActive = 1;

-- A shirt number can be used by only one active player in a team per season
CREATE UNIQUE INDEX UX_PlayerRegistrations_ActiveShirt
    ON dbo.PlayerRegistrations (TeamId, SeasonId, ShirtNumber) WHERE IsActive = 1;

/* ---------- Matches ---------- */
CREATE TABLE dbo.Matches (
    MatchId      INT IDENTITY(1,1) NOT NULL,
    SeasonId     INT          NOT NULL,
    RoundNo      TINYINT      NOT NULL,
    HomeTeamId   INT          NOT NULL,
    AwayTeamId   INT          NOT NULL,
    StadiumId    INT          NOT NULL,
    KickOff      DATETIME2(0) NOT NULL,
    Status       VARCHAR(10)  NOT NULL CONSTRAINT DF_Matches_Status DEFAULT ('Scheduled'),
    HomeGoals    TINYINT      NULL,
    AwayGoals    TINYINT      NULL,
    CONSTRAINT PK_Matches            PRIMARY KEY (MatchId),
    CONSTRAINT UQ_Matches_Fixture    UNIQUE (SeasonId, HomeTeamId, AwayTeamId),
    CONSTRAINT CK_Matches_Round      CHECK (RoundNo >= 1),
    CONSTRAINT CK_Matches_Teams      CHECK (HomeTeamId <> AwayTeamId),
    CONSTRAINT CK_Matches_Status     CHECK (Status IN ('Scheduled', 'Played', 'Postponed')),
    CONSTRAINT CK_Matches_Score      CHECK (
        (Status = 'Played' AND HomeGoals IS NOT NULL AND AwayGoals IS NOT NULL)
     OR (Status <> 'Played' AND HomeGoals IS NULL AND AwayGoals IS NULL)),
    CONSTRAINT FK_Matches_Seasons    FOREIGN KEY (SeasonId)   REFERENCES dbo.Seasons (SeasonId),
    CONSTRAINT FK_Matches_HomeTeam   FOREIGN KEY (HomeTeamId) REFERENCES dbo.Teams (TeamId),
    CONSTRAINT FK_Matches_AwayTeam   FOREIGN KEY (AwayTeamId) REFERENCES dbo.Teams (TeamId),
    CONSTRAINT FK_Matches_Stadiums   FOREIGN KEY (StadiumId)  REFERENCES dbo.Stadiums (StadiumId)
);

/* ---------- Goals ---------- */
CREATE TABLE dbo.Goals (
    GoalId       INT IDENTITY(1,1) NOT NULL,
    MatchId      INT      NOT NULL,
    PlayerId     INT      NOT NULL,
    TeamId       INT      NOT NULL,                -- team that gets the goal
    Minute       TINYINT  NOT NULL,
    IsPenalty    BIT      NOT NULL CONSTRAINT DF_Goals_IsPenalty DEFAULT (0),
    IsOwnGoal    BIT      NOT NULL CONSTRAINT DF_Goals_IsOwnGoal DEFAULT (0),
    CONSTRAINT PK_Goals              PRIMARY KEY (GoalId),
    CONSTRAINT CK_Goals_Minute       CHECK (Minute BETWEEN 1 AND 120),
    CONSTRAINT CK_Goals_PenaltyOwn   CHECK (NOT (IsPenalty = 1 AND IsOwnGoal = 1)),
    CONSTRAINT FK_Goals_Matches      FOREIGN KEY (MatchId)  REFERENCES dbo.Matches (MatchId),
    CONSTRAINT FK_Goals_Players      FOREIGN KEY (PlayerId) REFERENCES dbo.Players (PlayerId),
    CONSTRAINT FK_Goals_Teams        FOREIGN KEY (TeamId)   REFERENCES dbo.Teams (TeamId)
);

/* ---------- Cards ---------- */
CREATE TABLE dbo.Cards (
    CardId       INT IDENTITY(1,1) NOT NULL,
    MatchId      INT         NOT NULL,
    PlayerId     INT         NOT NULL,
    Minute       TINYINT     NOT NULL,
    CardType     VARCHAR(6)  NOT NULL CONSTRAINT DF_Cards_CardType DEFAULT ('Yellow'),
    CONSTRAINT PK_Cards          PRIMARY KEY (CardId),
    CONSTRAINT CK_Cards_Minute   CHECK (Minute BETWEEN 1 AND 120),
    CONSTRAINT CK_Cards_Type     CHECK (CardType IN ('Yellow', 'Red')),
    CONSTRAINT FK_Cards_Matches  FOREIGN KEY (MatchId)  REFERENCES dbo.Matches (MatchId),
    CONSTRAINT FK_Cards_Players  FOREIGN KEY (PlayerId) REFERENCES dbo.Players (PlayerId)
);
GO

PRINT 'FootballLeague database and tables created.';
GO
