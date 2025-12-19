/*******************************************************
پروژه تحلیل موسیقی رادیو جوان
دانشجو: امیرحسین عامری
استاد: عادل سیاحی
********************************************************/

-- ۱. ایجاد دیتابیس (اگر قبلاً ساخته نشده)
-- USE MusicDB; 
-- GO

-- ۲. ساخت جداول (مأموریت سطح ۲)
IF OBJECT_ID('AudioFeatures', 'U') IS NOT NULL DROP TABLE AudioFeatures;
IF OBJECT_ID('Songs', 'U') IS NOT NULL DROP TABLE Songs;
IF OBJECT_ID('Artists', 'U') IS NOT NULL DROP TABLE Artists;

CREATE TABLE Artists (
    ArtistID INT IDENTITY(1,1) PRIMARY KEY,
    ArtistName NVARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE Songs (
    SongID INT IDENTITY(1,1) PRIMARY KEY,
    Title NVARCHAR(255),
    ArtistID INT,
    PlayCount BIGINT,
    LikeCount BIGINT,
    PubDate DATE,
    FOREIGN KEY (ArtistID) REFERENCES Artists(ArtistID)
);

CREATE TABLE AudioFeatures (
    FeatureID INT IDENTITY(1,1) PRIMARY KEY,
    SongID INT UNIQUE,
    Danceability FLOAT,
    Energy FLOAT,
    Valence FLOAT,
    Speechiness FLOAT,
    Tempo FLOAT,
    FOREIGN KEY (SongID) REFERENCES Songs(SongID)
);
GO

-- ۳. ساخت تابع سفارشی (مأموریت ویژه)
CREATE OR ALTER FUNCTION GetMusicCategory (@speech FLOAT)
RETURNS NVARCHAR(20)
AS
BEGIN
    RETURN (CASE 
        WHEN @speech > 0.66 THEN N'رپ/گفتاری'
        WHEN @speech > 0.33 THEN N'ترکیبی'
        ELSE N'آواز/ملودیک'
    END)
END;
GO

-- ۴. انتقال داده‌ها از جدول خام به جداول اصلی (نرمال‌سازی)
-- نکته: فرض بر این است که جدول RawData قبلاً ایمپورت شده است
INSERT INTO Artists (ArtistName)
SELECT DISTINCT TRIM(artistName) FROM RawData WHERE artistName IS NOT NULL;

INSERT INTO Songs (Title, ArtistID, PlayCount, LikeCount, PubDate)
SELECT DISTINCT TRIM(r.musicName), a.ArtistID, r.Radiojavan_play, r.Radiojavan_likes, 
       TRY_CAST(r.pubdate AS DATE)
FROM RawData r
JOIN Artists a ON TRIM(r.artistName) = a.ArtistName;

INSERT INTO AudioFeatures (SongID, Danceability, Energy, Valence, Speechiness, Tempo)
SELECT s.SongID, MAX(r.danceability), MAX(r.energy), MAX(r.valence), MAX(r.speechiness), MAX(r.tempo)
FROM RawData r
JOIN Songs s ON TRIM(r.musicName) = s.Title
GROUP BY s.SongID;
GO

-- ۵. کوئری‌های تحلیلی (مأموریت سطح ۳)

-- الف) ۱۰ آهنگ پربازدید
SELECT TOP 10 Title, PlayCount FROM Songs ORDER BY PlayCount DESC;

-- ب) محبوب‌ترین خوانندگان (میانگین لایک)
SELECT TOP 5 a.ArtistName, AVG(s.LikeCount) as AvgLikes
FROM Artists a
JOIN Songs s ON a.ArtistID = s.ArtistID
GROUP BY a.ArtistName
ORDER BY AvgLikes DESC;

-- ج) تحلیل سبک‌ها با استفاده از تابع
SELECT dbo.GetMusicCategory(af.Speechiness) AS [Style], 
       COUNT(*) AS [Count],
       AVG(s.LikeCount) AS [AvgLikes]
FROM Songs s
JOIN AudioFeatures af ON s.SongID = af.SongID
GROUP BY dbo.GetMusicCategory(af.Speechiness);

-- د) آهنگ‌های شاد و پرانرژی
SELECT TOP 10 s.Title, s.LikeCount, af.Valence, af.Energy
FROM Songs s
JOIN AudioFeatures af ON s.SongID = af.SongID
ORDER BY af.Valence DESC;