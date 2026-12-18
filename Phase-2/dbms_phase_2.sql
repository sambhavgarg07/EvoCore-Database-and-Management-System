DROP DATABASE IF EXISTS evocore_phase2;
CREATE DATABASE evocore_phase2;
USE evocore_phase2;

CREATE TABLE UNIVERSITY (
    University_ID   INT PRIMARY KEY,
    University_Name VARCHAR(120) NOT NULL,
    Location        VARCHAR(150) NOT NULL
);

CREATE TABLE BRANCH (
    Branch_ID   INT PRIMARY KEY,
    Branch_Name VARCHAR(100) NOT NULL
);

CREATE TABLE SPECIALIZATION (
    Specialization_ID   INT PRIMARY KEY,
    Specialization_Name VARCHAR(100) NOT NULL
);

CREATE TABLE ROADMAP (
    Roadmap_ID  INT PRIMARY KEY,
    Title       VARCHAR(150) NOT NULL,
    Description TEXT
);

CREATE TABLE STUDENT (
    Student_ID        INT PRIMARY KEY,
    Name              VARCHAR(100) NOT NULL,
    Email             VARCHAR(150) NOT NULL,
    Year              TINYINT NOT NULL CHECK (Year BETWEEN 1 AND 6),
    University_ID     INT NOT NULL,
    Branch_ID         INT NOT NULL,
    Specialization_ID INT NOT NULL,
    FOREIGN KEY (University_ID)     REFERENCES UNIVERSITY(University_ID),
    FOREIGN KEY (Branch_ID)         REFERENCES BRANCH(Branch_ID),
    FOREIGN KEY (Specialization_ID) REFERENCES SPECIALIZATION(Specialization_ID)
);

CREATE TABLE QUEST (
    Quest_ID    INT PRIMARY KEY,
    Roadmap_ID  INT NOT NULL,
    Title       VARCHAR(150) NOT NULL,
    Description TEXT,
    Quest_Type  VARCHAR(20) NOT NULL CHECK (Quest_Type IN ('Quiz','Coding')),
    XP_Value    INT NOT NULL DEFAULT 0 CHECK (XP_Value >= 0),
    Coin_Value  INT NOT NULL DEFAULT 0 CHECK (Coin_Value >= 0),
    Status      VARCHAR(20) NOT NULL DEFAULT 'Active',
    FOREIGN KEY (Roadmap_ID) REFERENCES ROADMAP(Roadmap_ID)
);

CREATE TABLE QUIZ (
    Quiz_ID     INT PRIMARY KEY,
    Quest_ID    INT UNIQUE,
    Title       VARCHAR(150) NOT NULL,
    Description TEXT,
    FOREIGN KEY (Quest_ID) REFERENCES QUEST(Quest_ID)
);

CREATE TABLE QUESTION (
    Question_ID    INT PRIMARY KEY,
    Quiz_ID        INT NOT NULL,
    Question_Text  TEXT NOT NULL,
    Options        TEXT NOT NULL,
    Correct_Answer VARCHAR(255) NOT NULL,
    FOREIGN KEY (Quiz_ID) REFERENCES QUIZ(Quiz_ID)
);

CREATE TABLE CODING_CHALLENGE (
    Coding_Challenge_ID INT PRIMARY KEY,
    Quest_ID            INT UNIQUE,
    Problem_Statement   TEXT NOT NULL,
    Difficulty          VARCHAR(20) NOT NULL CHECK (Difficulty IN ('Easy','Medium','Hard')),
    XP_Value            INT NOT NULL DEFAULT 0 CHECK (XP_Value >= 0),
    FOREIGN KEY (Quest_ID) REFERENCES QUEST(Quest_ID)
);

CREATE TABLE QUEST_COMPLETION (
    Completion_ID     INT PRIMARY KEY,
    Student_ID        INT NOT NULL,
    Quest_ID          INT NOT NULL,
    Completion_Status VARCHAR(20) NOT NULL
        CHECK (Completion_Status IN ('Not Started','In Progress','Completed')),
    Completion_Date   DATE,
    Score             DECIMAL(5,2) CHECK (Score BETWEEN 0 AND 100),
    XP_Earned         INT NOT NULL DEFAULT 0 CHECK (XP_Earned >= 0),
    Coins_Earned      INT NOT NULL DEFAULT 0 CHECK (Coins_Earned >= 0),
    UNIQUE (Student_ID, Quest_ID),
    FOREIGN KEY (Student_ID) REFERENCES STUDENT(Student_ID),
    FOREIGN KEY (Quest_ID)   REFERENCES QUEST(Quest_ID)
);

CREATE TABLE LEADERBOARD (
    Leaderboard_ID INT PRIMARY KEY,
    Student_ID     INT NOT NULL UNIQUE,
    `Rank`         INT NOT NULL CHECK (`Rank` > 0),
    Total_XP       INT NOT NULL DEFAULT 0 CHECK (Total_XP >= 0),
    Last_Updated   DATE NOT NULL,
    FOREIGN KEY (Student_ID) REFERENCES STUDENT(Student_ID)
);

CREATE TABLE STUDENT_ROADMAP (
    Student_ID INT NOT NULL,
    Roadmap_ID INT NOT NULL,
    PRIMARY KEY (Student_ID, Roadmap_ID),
    FOREIGN KEY (Student_ID) REFERENCES STUDENT(Student_ID),
    FOREIGN KEY (Roadmap_ID) REFERENCES ROADMAP(Roadmap_ID)
);

CREATE TABLE REWARD (
    Reward_ID     INT PRIMARY KEY,
    Reward_Name   VARCHAR(120) NOT NULL,
    Description   TEXT,
    Coin_Cost     INT NOT NULL CHECK (Coin_Cost >= 0),
    Reward_Status VARCHAR(20) NOT NULL DEFAULT 'Available'
);


SHOW TABLES;
DESCRIBE STUDENT;
DESCRIBE QUEST;
DESCRIBE QUESTION;
DESCRIBE QUEST_COMPLETION;
DESCRIBE LEADERBOARD;