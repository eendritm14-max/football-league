/* =====================================================================
   Football League Management System - 03_logic.sql
   Views, CRUD procedures for Players, business procedures with
   transactions, 5 report queries and example EXEC calls.
   Run after 01_schema.sql and 02_seed.sql.
   ===================================================================== */

USE FootballLeague;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* =====================================================================
   VIEWS
   ===================================================================== */

-- View 1: league table (standings) for every season.
-- Win = 3 points, draw = 1, loss = 0. Teams with no played match still appear.
CREATE OR ALTER VIEW dbo.vw_Standings
AS
WITH Results AS (
    SELECT SeasonId, HomeTeamId AS TeamId,
           CAST(HomeGoals AS INT) AS GoalsFor, CAST(AwayGoals AS INT) AS GoalsAgainst
    FROM dbo.Matches
    WHERE Status = 'Played'
    UNION ALL
    SELECT SeasonId, AwayTeamId,
           CAST(AwayGoals AS INT), CAST(HomeGoals AS INT)
    FROM dbo.Matches
    WHERE Status = 'Played'
)
SELECT  st.SeasonId,
        s.Name                                                         AS Season,
        t.TeamId,
        t.Name                                                         AS Team,
        COUNT(r.TeamId)                                                AS Played,
        SUM(CASE WHEN r.GoalsFor >  r.GoalsAgainst THEN 1 ELSE 0 END)  AS Won,
        SUM(CASE WHEN r.GoalsFor =  r.GoalsAgainst THEN 1 ELSE 0 END)  AS Drawn,
        SUM(CASE WHEN r.GoalsFor <  r.GoalsAgainst THEN 1 ELSE 0 END)  AS Lost,
        ISNULL(SUM(r.GoalsFor), 0)                                     AS GoalsFor,
        ISNULL(SUM(r.GoalsAgainst), 0)                                 AS GoalsAgainst,
        ISNULL(SUM(r.GoalsFor - r.GoalsAgainst), 0)                    AS GoalDifference,
        SUM(CASE WHEN r.GoalsFor >  r.GoalsAgainst THEN 3
                 WHEN r.GoalsFor =  r.GoalsAgainst THEN 1
                 ELSE 0 END)                                           AS Points
FROM dbo.SeasonTeams st
JOIN dbo.Seasons s       ON s.SeasonId = st.SeasonId
JOIN dbo.Teams t         ON t.TeamId   = st.TeamId
LEFT JOIN Results r      ON r.SeasonId = st.SeasonId AND r.TeamId = st.TeamId
GROUP BY st.SeasonId, s.Name, t.TeamId, t.Name;
GO

-- View 2: goal scorers per season (own goals are not counted for the player).
CREATE OR ALTER VIEW dbo.vw_TopScorers
AS
SELECT  m.SeasonId,
        s.Name                              AS Season,
        p.PlayerId,
        p.FirstName + N' ' + p.LastName     AS Player,
        t.Name                              AS Team,
        COUNT(*)                            AS Goals,
        SUM(CAST(g.IsPenalty AS INT))       AS Penalties
FROM dbo.Goals g
JOIN dbo.Matches m  ON m.MatchId  = g.MatchId
JOIN dbo.Seasons s  ON s.SeasonId = m.SeasonId
JOIN dbo.Players p  ON p.PlayerId = g.PlayerId
JOIN dbo.Teams t    ON t.TeamId   = g.TeamId
WHERE g.IsOwnGoal = 0
GROUP BY m.SeasonId, s.Name, p.PlayerId, p.FirstName, p.LastName, t.Name;
GO

/* =====================================================================
   CRUD PROCEDURES - main table: Players
   ===================================================================== */

-- CREATE
CREATE OR ALTER PROCEDURE dbo.usp_Player_Create
    @FirstName    NVARCHAR(50),
    @LastName     NVARCHAR(50),
    @DateOfBirth  DATE,
    @PositionCode CHAR(2),
    @Nationality  NVARCHAR(50) = N'Kosovo',
    @NewPlayerId  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LTRIM(RTRIM(ISNULL(@FirstName, N''))) = N'' OR LTRIM(RTRIM(ISNULL(@LastName, N''))) = N''
        THROW 50001, 'First name and last name are required.', 1;

    DECLARE @PositionId INT = (SELECT PositionId FROM dbo.Positions WHERE Code = @PositionCode);
    IF @PositionId IS NULL
        THROW 50002, 'Unknown position code. Use GK, DF, MF or FW.', 1;

    INSERT INTO dbo.Players (FirstName, LastName, DateOfBirth, Nationality, PositionId)
    VALUES (LTRIM(RTRIM(@FirstName)), LTRIM(RTRIM(@LastName)), @DateOfBirth, @Nationality, @PositionId);

    SET @NewPlayerId = SCOPE_IDENTITY();
END
GO

-- READ (one player, with position and current team if any)
CREATE OR ALTER PROCEDURE dbo.usp_Player_GetById
    @PlayerId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Players WHERE PlayerId = @PlayerId)
        THROW 50003, 'Player not found.', 1;

    SELECT  p.PlayerId, p.FirstName, p.LastName, p.DateOfBirth, p.Nationality,
            pos.Name AS PositionName, p.IsActive,
            t.Name   AS CurrentTeam, r.ShirtNumber
    FROM dbo.Players p
    JOIN dbo.Positions pos ON pos.PositionId = p.PositionId
    LEFT JOIN dbo.PlayerRegistrations r
           ON r.PlayerId = p.PlayerId AND r.IsActive = 1
          AND r.SeasonId = (SELECT SeasonId FROM dbo.Seasons WHERE IsCurrent = 1)
    LEFT JOIN dbo.Teams t ON t.TeamId = r.TeamId
    WHERE p.PlayerId = @PlayerId;
END
GO

-- UPDATE
CREATE OR ALTER PROCEDURE dbo.usp_Player_Update
    @PlayerId     INT,
    @FirstName    NVARCHAR(50),
    @LastName     NVARCHAR(50),
    @DateOfBirth  DATE,
    @PositionCode CHAR(2),
    @Nationality  NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Players WHERE PlayerId = @PlayerId)
        THROW 50003, 'Player not found.', 1;

    IF LTRIM(RTRIM(ISNULL(@FirstName, N''))) = N'' OR LTRIM(RTRIM(ISNULL(@LastName, N''))) = N''
        THROW 50001, 'First name and last name are required.', 1;

    DECLARE @PositionId INT = (SELECT PositionId FROM dbo.Positions WHERE Code = @PositionCode);
    IF @PositionId IS NULL
        THROW 50002, 'Unknown position code. Use GK, DF, MF or FW.', 1;

    UPDATE dbo.Players
    SET FirstName   = LTRIM(RTRIM(@FirstName)),
        LastName    = LTRIM(RTRIM(@LastName)),
        DateOfBirth = @DateOfBirth,
        PositionId  = @PositionId,
        Nationality = @Nationality
    WHERE PlayerId = @PlayerId;
END
GO

-- DELETE (soft delete: goals and cards must keep their history,
-- so the player is deactivated and removed from the squad instead)
CREATE OR ALTER PROCEDURE dbo.usp_Player_Delete
    @PlayerId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Players WHERE PlayerId = @PlayerId AND IsActive = 1)
        THROW 50011, 'Player not found or already inactive.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
            UPDATE dbo.PlayerRegistrations SET IsActive = 0 WHERE PlayerId = @PlayerId AND IsActive = 1;
            UPDATE dbo.Players SET IsActive = 0 WHERE PlayerId = @PlayerId;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

/* =====================================================================
   BUSINESS PROCEDURES
   ===================================================================== */

-- Business procedure 1 (transaction + TRY...CATCH):
-- Transfer a player to another team in the current season.
-- Rules: player active, team plays this season, not the same team,
-- shirt number free in the new team, squad limit of 25 players.
CREATE OR ALTER PROCEDURE dbo.usp_TransferPlayer
    @PlayerId    INT,
    @ToTeamId    INT,
    @ShirtNumber TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @SeasonId INT, @FromTeamId INT, @Msg NVARCHAR(200);

    BEGIN TRY
        SELECT @SeasonId = SeasonId FROM dbo.Seasons WHERE IsCurrent = 1;
        IF @SeasonId IS NULL
            THROW 50010, 'There is no current season.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Players WHERE PlayerId = @PlayerId AND IsActive = 1)
            THROW 50011, 'Player not found or inactive.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.SeasonTeams WHERE SeasonId = @SeasonId AND TeamId = @ToTeamId)
            THROW 50012, 'Team does not play in the current season.', 1;

        SELECT @FromTeamId = TeamId
        FROM dbo.PlayerRegistrations
        WHERE PlayerId = @PlayerId AND SeasonId = @SeasonId AND IsActive = 1;

        IF @FromTeamId = @ToTeamId
            THROW 50013, 'Player already plays for this team.', 1;

        IF EXISTS (SELECT 1 FROM dbo.PlayerRegistrations
                   WHERE TeamId = @ToTeamId AND SeasonId = @SeasonId
                     AND ShirtNumber = @ShirtNumber AND IsActive = 1)
        BEGIN
            SET @Msg = CONCAT(N'Shirt number ', @ShirtNumber, N' is already taken in this team.');
            THROW 50014, @Msg, 1;
        END

        IF (SELECT COUNT(*) FROM dbo.PlayerRegistrations
            WHERE TeamId = @ToTeamId AND SeasonId = @SeasonId AND IsActive = 1) >= 25
            THROW 50015, 'Squad limit reached: a team can have at most 25 players.', 1;

        BEGIN TRANSACTION;
            -- 1) close the old registration (if the player had one)
            UPDATE dbo.PlayerRegistrations
            SET IsActive = 0
            WHERE PlayerId = @PlayerId AND SeasonId = @SeasonId AND IsActive = 1;

            -- 2) register the player with the new team
            INSERT INTO dbo.PlayerRegistrations (PlayerId, TeamId, SeasonId, ShirtNumber)
            VALUES (@PlayerId, @ToTeamId, @SeasonId, @ShirtNumber);
        COMMIT TRANSACTION;

        SELECT p.FirstName + N' ' + p.LastName AS Player,
               ISNULL(ft.Name, N'(free agent)')  AS FromTeam,
               tt.Name                          AS ToTeam,
               @ShirtNumber                     AS ShirtNumber
        FROM dbo.Players p
        LEFT JOIN dbo.Teams ft ON ft.TeamId = @FromTeamId
        JOIN dbo.Teams tt      ON tt.TeamId = @ToTeamId
        WHERE p.PlayerId = @PlayerId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

-- Business procedure 2: record the final score of a match.
-- Rules: match exists, is Scheduled (not Played/Postponed), has already kicked off.
CREATE OR ALTER PROCEDURE dbo.usp_RecordMatchResult
    @MatchId   INT,
    @HomeGoals TINYINT,
    @AwayGoals TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Status VARCHAR(10), @KickOff DATETIME2(0);

    BEGIN TRY
        SELECT @Status = Status, @KickOff = KickOff FROM dbo.Matches WHERE MatchId = @MatchId;

        IF @Status IS NULL
            THROW 50020, 'Match not found.', 1;
        IF @Status = 'Played'
            THROW 50021, 'Result already recorded for this match.', 1;
        IF @Status = 'Postponed'
            THROW 50022, 'Match is postponed. Reschedule it before recording a result.', 1;
        IF @KickOff > SYSDATETIME()
            THROW 50023, 'Match has not been played yet.', 1;
        IF @HomeGoals > 30 OR @AwayGoals > 30
            THROW 50024, 'Score is not realistic. Check the numbers.', 1;

        BEGIN TRANSACTION;
            UPDATE dbo.Matches
            SET HomeGoals = @HomeGoals, AwayGoals = @AwayGoals, Status = 'Played'
            WHERE MatchId = @MatchId;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

/* =====================================================================
   REPORT QUERIES (all for the current season)
   ===================================================================== */

-- Report 1 (view + window function):
-- What is the league table of the current season, and where does each team rank?
SELECT  RANK() OVER (ORDER BY v.Points DESC, v.GoalDifference DESC, v.GoalsFor DESC) AS LeaguePosition,
        v.Team, v.Played, v.Won, v.Drawn, v.Lost,
        v.GoalsFor, v.GoalsAgainst, v.GoalDifference, v.Points
FROM dbo.vw_Standings v
JOIN dbo.Seasons s ON s.SeasonId = v.SeasonId
WHERE s.IsCurrent = 1
ORDER BY LeaguePosition, v.Team;
GO

-- Report 2 (JOIN + GROUP BY + HAVING):
-- Which players have scored at least 2 goals this season (own goals not counted)?
SELECT  p.FirstName + N' ' + p.LastName AS Player,
        t.Name                         AS Team,
        COUNT(*)                       AS Goals,
        SUM(CAST(g.IsPenalty AS INT))  AS Penalties
FROM dbo.Goals g
JOIN dbo.Matches m ON m.MatchId  = g.MatchId
JOIN dbo.Seasons s ON s.SeasonId = m.SeasonId AND s.IsCurrent = 1
JOIN dbo.Players p ON p.PlayerId = g.PlayerId
JOIN dbo.Teams t   ON t.TeamId   = g.TeamId
WHERE g.IsOwnGoal = 0
GROUP BY p.PlayerId, p.FirstName, p.LastName, t.Name
HAVING COUNT(*) >= 2
ORDER BY Goals DESC, Player;
GO

-- Report 3 (LEFT JOIN):
-- Which registered players have not scored a goal yet this season?
SELECT  t.Name                         AS Team,
        p.FirstName + N' ' + p.LastName AS Player,
        pos.Name                       AS PositionName,
        r.ShirtNumber
FROM dbo.PlayerRegistrations r
JOIN dbo.Seasons s     ON s.SeasonId   = r.SeasonId AND s.IsCurrent = 1
JOIN dbo.Players p     ON p.PlayerId   = r.PlayerId
JOIN dbo.Positions pos ON pos.PositionId = p.PositionId
JOIN dbo.Teams t       ON t.TeamId     = r.TeamId
LEFT JOIN (
    SELECT DISTINCT g.PlayerId, m.SeasonId
    FROM dbo.Goals g
    JOIN dbo.Matches m ON m.MatchId = g.MatchId
    WHERE g.IsOwnGoal = 0
) sc ON sc.PlayerId = r.PlayerId AND sc.SeasonId = r.SeasonId
WHERE r.IsActive = 1
  AND sc.PlayerId IS NULL
ORDER BY t.Name, r.ShirtNumber;
GO

-- Report 4 (CTE):
-- Which teams collect more points per game at home than away this season?
WITH VenuePoints AS (
    SELECT m.HomeTeamId AS TeamId, 'Home' AS Venue,
           CASE WHEN m.HomeGoals > m.AwayGoals THEN 3 WHEN m.HomeGoals = m.AwayGoals THEN 1 ELSE 0 END AS Pts
    FROM dbo.Matches m
    JOIN dbo.Seasons s ON s.SeasonId = m.SeasonId AND s.IsCurrent = 1
    WHERE m.Status = 'Played'
    UNION ALL
    SELECT m.AwayTeamId, 'Away',
           CASE WHEN m.AwayGoals > m.HomeGoals THEN 3 WHEN m.AwayGoals = m.HomeGoals THEN 1 ELSE 0 END
    FROM dbo.Matches m
    JOIN dbo.Seasons s ON s.SeasonId = m.SeasonId AND s.IsCurrent = 1
    WHERE m.Status = 'Played'
),
PerTeam AS (
    SELECT TeamId,
           AVG(CASE WHEN Venue = 'Home' THEN Pts * 1.0 END) AS HomePointsPerGame,
           AVG(CASE WHEN Venue = 'Away' THEN Pts * 1.0 END) AS AwayPointsPerGame
    FROM VenuePoints
    GROUP BY TeamId
)
SELECT  t.Name AS Team,
        CAST(pt.HomePointsPerGame AS DECIMAL(4,2)) AS HomePointsPerGame,
        CAST(pt.AwayPointsPerGame AS DECIMAL(4,2)) AS AwayPointsPerGame
FROM PerTeam pt
JOIN dbo.Teams t ON t.TeamId = pt.TeamId
WHERE pt.HomePointsPerGame > pt.AwayPointsPerGame
ORDER BY pt.HomePointsPerGame - pt.AwayPointsPerGame DESC;
GO

-- Report 5 (subquery):
-- Which players are at risk of suspension (3 or more yellow cards, or a red card) this season?
SELECT  p.FirstName + N' ' + p.LastName AS Player,
        t.Name AS Team,
        (SELECT COUNT(*) FROM dbo.Cards c JOIN dbo.Matches m ON m.MatchId = c.MatchId
         WHERE c.PlayerId = p.PlayerId AND m.SeasonId = r.SeasonId AND c.CardType = 'Yellow') AS YellowCards,
        (SELECT COUNT(*) FROM dbo.Cards c JOIN dbo.Matches m ON m.MatchId = c.MatchId
         WHERE c.PlayerId = p.PlayerId AND m.SeasonId = r.SeasonId AND c.CardType = 'Red')    AS RedCards
FROM dbo.PlayerRegistrations r
JOIN dbo.Seasons s ON s.SeasonId = r.SeasonId AND s.IsCurrent = 1
JOIN dbo.Players p ON p.PlayerId = r.PlayerId
JOIN dbo.Teams t   ON t.TeamId   = r.TeamId
WHERE r.IsActive = 1
  AND p.PlayerId IN (
        SELECT c.PlayerId
        FROM dbo.Cards c
        JOIN dbo.Matches m ON m.MatchId = c.MatchId
        WHERE m.SeasonId = r.SeasonId
        GROUP BY c.PlayerId
        HAVING SUM(CASE WHEN c.CardType = 'Yellow' THEN 1 ELSE 0 END) >= 3
            OR SUM(CASE WHEN c.CardType = 'Red'    THEN 1 ELSE 0 END) >= 1)
ORDER BY RedCards DESC, YellowCards DESC;
GO

/* =====================================================================
   EXAMPLE CALLS
   ===================================================================== */

-- CRUD on Players: create, read, update, delete (soft)
DECLARE @NewId INT;
EXEC dbo.usp_Player_Create
     @FirstName = N'Ermal', @LastName = N'Kelmendi', @DateOfBirth = '2003-06-14',
     @PositionCode = 'MF', @NewPlayerId = @NewId OUTPUT;
EXEC dbo.usp_Player_GetById @PlayerId = @NewId;
EXEC dbo.usp_Player_Update
     @PlayerId = @NewId, @FirstName = N'Ermal', @LastName = N'Kelmendi', @DateOfBirth = '2003-06-14',
     @PositionCode = 'FW', @Nationality = N'Albania';
EXEC dbo.usp_Player_GetById @PlayerId = @NewId;
EXEC dbo.usp_Player_Delete @PlayerId = @NewId;
EXEC dbo.usp_Player_GetById @PlayerId = @NewId;   -- IsActive is now 0
GO

-- Transfer: free agent Blerim Rexhepi (PlayerId 25) joins KF Rugova (TeamId 3) with shirt 11. Succeeds.
EXEC dbo.usp_TransferPlayer @PlayerId = 25, @ToTeamId = 3, @ShirtNumber = 11;
GO

-- Record the result of round 4 match FC Mitrovica Lions - KF Drenica United (MatchId 13). Succeeds.
EXEC dbo.usp_RecordMatchResult @MatchId = 13, @HomeGoals = 1, @AwayGoals = 1;
GO

-- EXPECTED TO FAIL: Florent Dema (PlayerId 12) to FC Dardania (TeamId 1) with shirt 9,
-- which Valon Hoxha already wears. Error 50014, and nothing is changed (rollback).
EXEC dbo.usp_TransferPlayer @PlayerId = 12, @ToTeamId = 1, @ShirtNumber = 9;
GO

-- Check: the standings now include the new 1-1 result.
SELECT Team, Played, Points FROM dbo.vw_Standings v
JOIN dbo.Seasons s ON s.SeasonId = v.SeasonId AND s.IsCurrent = 1
ORDER BY Points DESC, GoalDifference DESC;
GO
