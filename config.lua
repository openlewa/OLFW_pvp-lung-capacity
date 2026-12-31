Config = {}

-- Starting breath time in seconds. Diving unlocks more, up to MaxSeconds.
Config.StartSeconds = 15
Config.MaxSeconds = 80
-- Seconds spent underwater needed to unlock one extra second of lung volume.
Config.UnlockEverySeconds = 20
-- Client reports dive time in small steps. The server ignores larger jumps.
Config.ReportSeconds = 2
Config.MaxReportSeconds = 4
