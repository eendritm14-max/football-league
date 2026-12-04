/* =====================================================================
   Football League Management System - 02_seed.sql
   Invented sample data. Run after 01_schema.sql on the empty database.
   Edge cases included:
     - KF Besiana played in 2025/26 but is not in the current season
     - Blerim Rexhepi is a free agent (no registration)
     - Agron Shala is an inactive (retired) player
     - Round 4: two matches kicked off but have no result yet, one is Postponed
     - An own goal, penalties, a red card and a player with 3 yellow cards
   ===================================================================== */

USE FootballLeague;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;

-- Lookup: positions
INSERT INTO dbo.Positions (Code, Name) VALUES
    (N'GK', N'Goalkeeper'),
    (N'DF', N'Defender'),
    (N'MF', N'Midfielder'),
    (N'FW', N'Forward');

-- Seasons
INSERT INTO dbo.Seasons (Name, StartDate, EndDate, IsCurrent) VALUES
    (N'2025/26', N'2025-08-09', N'2026-05-24', 0),
    (N'2026/27', N'2026-08-08', N'2027-05-23', 1);

-- Stadiums
INSERT INTO dbo.Stadiums (Name, City, Capacity) VALUES
    (N'Stadiumi Dardania', N'Prishtinë', 13500),
    (N'Stadiumi Ilirët', N'Prizren', 8200),
    (N'Stadiumi i Rugovës', N'Pejë', 6100),
    (N'Arena Sharri', N'Ferizaj', 4800),
    (N'Stadiumi Drenica', N'Skënderaj', 3900),
    (N'Mitrovica Park', N'Mitrovicë', 7400),
    (N'Stadiumi Besiana', N'Podujevë', 3000);

-- Teams
INSERT INTO dbo.Teams (Name, ShortName, City, FoundedYear, StadiumId, IsActive) VALUES
    (N'FC Dardania', N'DAR', N'Prishtinë', 1948, 1, 1),
    (N'KF Ilirët', N'ILI', N'Prizren', 1931, 2, 1),
    (N'KF Rugova', N'RUG', N'Pejë', 1957, 3, 1),
    (N'FC Sharri', N'SHA', N'Ferizaj', 1962, 4, 1),
    (N'KF Drenica United', N'DRE', N'Skënderaj', 1974, 5, 1),
    (N'FC Mitrovica Lions', N'MIT', N'Mitrovicë', 1945, 6, 1),
    (N'KF Besiana', N'BES', N'Podujevë', 1952, 7, 1);

-- Teams taking part in each season
INSERT INTO dbo.SeasonTeams (SeasonId, TeamId) VALUES
    (1, 1),
    (1, 2),
    (1, 3),
    (1, 4),
    (1, 5),
    (1, 7),
    (2, 1),
    (2, 2),
    (2, 3),
    (2, 4),
    (2, 5),
    (2, 6);

-- Players (4 per club, plus a free agent and a retired player)
INSERT INTO dbo.Players (FirstName, LastName, DateOfBirth, Nationality, PositionId, IsActive) VALUES
    (N'Arben', N'Krasniqi', N'1993-01-01', N'Albania', 1, 1),
    (N'Dren', N'Gashi', N'2000-06-04', N'Kosovo', 2, 1),
    (N'Leutrim', N'Berisha', N'1995-11-07', N'Kosovo', 3, 1),
    (N'Valon', N'Hoxha', N'2002-04-10', N'Kosovo', 4, 1),
    (N'Besnik', N'Morina', N'1997-09-13', N'Kosovo', 1, 1),
    (N'Fatos', N'Kelmendi', N'2004-02-16', N'Kosovo', 2, 1),
    (N'Gent', N'Bytyqi', N'1999-07-19', N'Albania', 3, 1),
    (N'Ardit', N'Rama', N'1994-12-22', N'Kosovo', 4, 1),
    (N'Kushtrim', N'Shala', N'2001-05-25', N'Kosovo', 1, 1),
    (N'Liridon', N'Zeqiri', N'1996-10-01', N'Kosovo', 2, 1),
    (N'Erion', N'Haxhiu', N'2003-03-04', N'Kosovo', 3, 1),
    (N'Florent', N'Dema', N'1998-08-07', N'Kosovo', 4, 1),
    (N'Mentor', N'Avdiu', N'1993-01-10', N'Albania', 1, 1),
    (N'Shkelzen', N'Osmani', N'2000-06-13', N'Kosovo', 2, 1),
    (N'Endrit', N'Pllana', N'1995-11-16', N'Kosovo', 3, 1),
    (N'Rinor', N'Sylejmani', N'2002-04-19', N'Kosovo', 4, 1),
    (N'Blend', N'Mustafa', N'1997-09-22', N'Kosovo', 1, 1),
    (N'Albin', N'Jashari', N'2004-02-25', N'Kosovo', 2, 1),
    (N'Dardan', N'Ahmeti', N'1999-07-01', N'Albania', 3, 1),
    (N'Lirim', N'Hyseni', N'1994-12-04', N'Kosovo', 4, 1),
    (N'Bujar', N'Mehmeti', N'2001-05-07', N'Kosovo', 1, 1),
    (N'Granit', N'Kastrati', N'1996-10-10', N'Kosovo', 2, 1),
    (N'Egzon', N'Rexha', N'2003-03-13', N'Kosovo', 3, 1),
    (N'Uran', N'Dobruna', N'1998-08-16', N'Kosovo', 4, 1),
    (N'Blerim', N'Rexhepi', N'1999-04-12', N'Kosovo', 4, 1),
    (N'Agron', N'Shala', N'1986-09-30', N'Kosovo', 3, 0);

-- Squad registrations
INSERT INTO dbo.PlayerRegistrations (PlayerId, TeamId, SeasonId, ShirtNumber, RegisteredOn, IsActive) VALUES
    (1, 1, 1, 1, N'2025-07-15', 1),
    (2, 1, 1, 4, N'2025-07-15', 1),
    (3, 1, 1, 8, N'2025-07-15', 1),
    (4, 1, 1, 9, N'2025-07-15', 1),
    (5, 2, 1, 1, N'2025-07-15', 1),
    (6, 2, 1, 4, N'2025-07-15', 1),
    (7, 2, 1, 8, N'2025-07-15', 1),
    (8, 2, 1, 9, N'2025-07-15', 1),
    (9, 3, 1, 1, N'2025-07-15', 1),
    (10, 3, 1, 4, N'2025-07-15', 1),
    (11, 3, 1, 8, N'2025-07-15', 1),
    (12, 3, 1, 9, N'2025-07-15', 1),
    (13, 4, 1, 1, N'2025-07-15', 1),
    (14, 4, 1, 4, N'2025-07-15', 1),
    (15, 4, 1, 8, N'2025-07-15', 1),
    (16, 4, 1, 9, N'2025-07-15', 1),
    (17, 5, 1, 1, N'2025-07-15', 1),
    (18, 5, 1, 4, N'2025-07-15', 1),
    (19, 5, 1, 8, N'2025-07-15', 1),
    (20, 5, 1, 9, N'2025-07-15', 1),
    (1, 1, 2, 1, N'2026-07-15', 1),
    (2, 1, 2, 4, N'2026-07-15', 1),
    (3, 1, 2, 8, N'2026-07-15', 1),
    (4, 1, 2, 9, N'2026-07-15', 1),
    (5, 2, 2, 1, N'2026-07-15', 1),
    (6, 2, 2, 4, N'2026-07-15', 1),
    (7, 2, 2, 8, N'2026-07-15', 1),
    (8, 2, 2, 9, N'2026-07-15', 1),
    (9, 3, 2, 1, N'2026-07-15', 1),
    (10, 3, 2, 4, N'2026-07-15', 1),
    (11, 3, 2, 8, N'2026-07-15', 1),
    (12, 3, 2, 9, N'2026-07-15', 1),
    (13, 4, 2, 1, N'2026-07-15', 1),
    (14, 4, 2, 4, N'2026-07-15', 1),
    (15, 4, 2, 8, N'2026-07-15', 1),
    (16, 4, 2, 9, N'2026-07-15', 1),
    (17, 5, 2, 1, N'2026-07-15', 1),
    (18, 5, 2, 4, N'2026-07-15', 1),
    (19, 5, 2, 8, N'2026-07-15', 1),
    (20, 5, 2, 9, N'2026-07-15', 1),
    (21, 6, 2, 1, N'2026-07-15', 1),
    (22, 6, 2, 4, N'2026-07-15', 1),
    (23, 6, 2, 8, N'2026-07-15', 1),
    (24, 6, 2, 9, N'2026-07-15', 1);

-- Matches (2025/26 history + 2026/27 rounds 1-5)
INSERT INTO dbo.Matches (SeasonId, RoundNo, HomeTeamId, AwayTeamId, StadiumId, KickOff, Status, HomeGoals, AwayGoals) VALUES
    (1, 1, 1, 7, 1, N'2025-08-16T17:00:00', N'Played', 2, 0),
    (1, 1, 2, 3, 2, N'2025-08-16T19:00:00', N'Played', 1, 1),
    (1, 2, 7, 4, 7, N'2025-08-23T17:00:00', N'Played', 0, 1),
    (2, 1, 1, 6, 1, N'2026-10-04T15:00:00', N'Played', 2, 1),
    (2, 1, 2, 5, 2, N'2026-10-04T17:30:00', N'Played', 0, 0),
    (2, 1, 3, 4, 3, N'2026-10-04T19:00:00', N'Played', 1, 2),
    (2, 2, 6, 4, 6, N'2026-10-18T15:00:00', N'Played', 1, 1),
    (2, 2, 5, 3, 5, N'2026-10-18T17:30:00', N'Played', 2, 0),
    (2, 2, 1, 2, 1, N'2026-10-18T19:00:00', N'Played', 3, 1),
    (2, 3, 2, 6, 2, N'2026-11-01T15:00:00', N'Played', 1, 0),
    (2, 3, 3, 1, 3, N'2026-11-01T17:30:00', N'Played', 0, 2),
    (2, 3, 4, 5, 4, N'2026-11-01T19:00:00', N'Played', 2, 1),
    (2, 4, 6, 5, 6, N'2026-11-29T15:00:00', N'Scheduled', NULL, NULL),
    (2, 4, 1, 4, 1, N'2026-11-29T17:30:00', N'Scheduled', NULL, NULL),
    (2, 4, 2, 3, 2, N'2026-11-29T19:00:00', N'Postponed', NULL, NULL),
    (2, 5, 3, 6, 3, N'2026-12-13T15:00:00', N'Scheduled', NULL, NULL),
    (2, 5, 4, 2, 4, N'2026-12-13T17:30:00', N'Scheduled', NULL, NULL),
    (2, 5, 5, 1, 5, N'2026-12-13T19:00:00', N'Scheduled', NULL, NULL);

-- Goals
INSERT INTO dbo.Goals (MatchId, PlayerId, TeamId, Minute, IsPenalty, IsOwnGoal) VALUES
    (1, 4, 1, 23, 0, 0),
    (1, 3, 1, 77, 0, 0),
    (2, 8, 2, 40, 0, 0),
    (2, 12, 3, 88, 1, 0),
    (3, 16, 4, 61, 0, 0),
    (4, 4, 1, 12, 1, 0),
    (4, 24, 6, 50, 0, 0),
    (4, 4, 1, 81, 0, 0),
    (6, 11, 3, 9, 0, 0),
    (6, 16, 4, 44, 0, 0),
    (6, 15, 4, 73, 0, 0),
    (7, 24, 6, 30, 0, 0),
    (7, 14, 4, 85, 0, 0),
    (8, 20, 5, 18, 0, 0),
    (8, 10, 5, 64, 0, 1),
    (9, 4, 1, 5, 0, 0),
    (9, 8, 2, 27, 0, 0),
    (9, 3, 1, 52, 0, 0),
    (9, 2, 1, 90, 0, 0),
    (10, 8, 2, 67, 1, 0),
    (11, 4, 1, 14, 0, 0),
    (11, 3, 1, 79, 0, 0),
    (12, 16, 4, 33, 0, 0),
    (12, 19, 5, 58, 0, 0),
    (12, 16, 4, 90, 1, 0);

-- Cards
INSERT INTO dbo.Cards (MatchId, PlayerId, Minute, CardType) VALUES
    (2, 6, 55, N'Yellow'),
    (4, 23, 66, N'Red'),
    (4, 2, 70, N'Yellow'),
    (5, 18, 34, N'Yellow'),
    (6, 10, 38, N'Yellow'),
    (8, 10, 21, N'Yellow'),
    (8, 19, 59, N'Yellow'),
    (11, 10, 49, N'Yellow'),
    (11, 11, 83, N'Yellow');

GO

PRINT 'Sample data inserted.';
SELECT 'Positions' AS TableName, COUNT(*) AS NumRows FROM dbo.Positions
UNION ALL SELECT 'Seasons', COUNT(*) FROM dbo.Seasons
UNION ALL SELECT 'Stadiums', COUNT(*) FROM dbo.Stadiums
UNION ALL SELECT 'Teams', COUNT(*) FROM dbo.Teams
UNION ALL SELECT 'SeasonTeams', COUNT(*) FROM dbo.SeasonTeams
UNION ALL SELECT 'Players', COUNT(*) FROM dbo.Players
UNION ALL SELECT 'PlayerRegistrations', COUNT(*) FROM dbo.PlayerRegistrations
UNION ALL SELECT 'Matches', COUNT(*) FROM dbo.Matches
UNION ALL SELECT 'Goals', COUNT(*) FROM dbo.Goals
UNION ALL SELECT 'Cards', COUNT(*) FROM dbo.Cards;
GO
