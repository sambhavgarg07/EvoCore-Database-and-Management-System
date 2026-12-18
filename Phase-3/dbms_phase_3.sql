USE evocore;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS STUDENT_ROADMAP, REWARD, LEADERBOARD, QUEST_COMPLETION,
    CODING_CHALLENGE, QUESTION_OPTION, QUESTION, QUIZ, QUEST, STUDENT,
    ROADMAP, SPECIALIZATION, BRANCH, UNIVERSITY;
SET FOREIGN_KEY_CHECKS = 1;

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
    Correct_Answer VARCHAR(255) NOT NULL,
    FOREIGN KEY (Quiz_ID) REFERENCES QUIZ(Quiz_ID)
);

CREATE TABLE QUESTION_OPTION (
    Question_ID INT NOT NULL,
    Option_No   TINYINT NOT NULL,
    Option_Text VARCHAR(255) NOT NULL,
    Is_Correct  BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (Question_ID, Option_No),
    FOREIGN KEY (Question_ID) REFERENCES QUESTION(Question_ID)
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

INSERT INTO UNIVERSITY VALUES (1, 'Chitkara University', 'Rajpura, Punjab');
INSERT INTO BRANCH VALUES (10, 'Computer Science and Engineering');
INSERT INTO SPECIALIZATION VALUES (20, 'Artificial Intelligence and Machine Learning');
INSERT INTO ROADMAP VALUES (100, 'Programming Foundations', 'A roadmap for building programming fundamentals.');

INSERT INTO STUDENT VALUES
(1001, 'Aarav Sharma', 'aarav@example.com', 2, 1, 10, 20),
(1002, 'Meera Kapoor', 'meera@example.com', 2, 1, 10, 20);

INSERT INTO QUEST VALUES
(2001, 100, 'Java Basics Quiz', 'Test basic Java concepts.', 'Quiz', 50, 10, 'Active'),
(2002, 100, 'Array Coding Challenge', 'Solve an array-based problem.', 'Coding', 80, 15, 'Active');

INSERT INTO QUIZ VALUES (3001, 2001, 'Java Basics', 'Questions about Java fundamentals.');
INSERT INTO QUESTION VALUES (4001, 3001, 'Which keyword creates a class in Java?', 'class');

INSERT INTO QUESTION_OPTION VALUES
(4001, 1, 'define', FALSE),
(4001, 2, 'class',  TRUE),
(4001, 3, 'struct', FALSE),
(4001, 4, 'new',    FALSE);

INSERT INTO CODING_CHALLENGE VALUES
(5001, 2002, 'Find the maximum element in an integer array.', 'Easy', 80);

INSERT INTO QUEST_COMPLETION VALUES
(6001, 1001, 2001, 'Completed',   '2026-11-10', 90.00, 50, 10),
(6002, 1002, 2002, 'In Progress', NULL,         NULL,   0,  0);

INSERT INTO LEADERBOARD VALUES
(7001, 1001, 1, 250, '2026-11-13'),
(7002, 1002, 2, 120, '2026-11-13');

INSERT INTO STUDENT_ROADMAP VALUES (1001, 100), (1002, 100);

INSERT INTO REWARD VALUES
(8001, 'Certificate Badge', 'A digital achievement badge.', 100, 'Available'),
(8002, 'Profile Theme',     'A theme customization reward.', 150, 'Available');

SELECT s.Student_ID, s.Name, u.University_Name,
       b.Branch_Name, sp.Specialization_Name
FROM STUDENT s
JOIN UNIVERSITY u ON s.University_ID = u.University_ID
JOIN BRANCH b ON s.Branch_ID = b.Branch_ID
JOIN SPECIALIZATION sp ON s.Specialization_ID = sp.Specialization_ID;

SELECT q.Quest_ID, q.Title AS Quest_Title,
       r.Title AS Roadmap_Title, q.Quest_Type
FROM QUEST q
JOIN ROADMAP r ON q.Roadmap_ID = r.Roadmap_ID;

SELECT qu.Quiz_ID, q.Question_ID, q.Question_Text,
       qo.Option_No, qo.Option_Text, qo.Is_Correct
FROM QUIZ qu
JOIN QUESTION q ON qu.Quiz_ID = q.Quiz_ID
JOIN QUESTION_OPTION qo ON q.Question_ID = qo.Question_ID
ORDER BY q.Question_ID, qo.Option_No;

SELECT s.Name, q.Title AS Quest_Title,
       qc.Completion_Status, qc.Score,
       qc.XP_Earned, qc.Coins_Earned
FROM QUEST_COMPLETION qc
JOIN STUDENT s ON qc.Student_ID = s.Student_ID
JOIN QUEST q ON qc.Quest_ID = q.Quest_ID;

SELECT s.Name, l.`Rank`, l.Total_XP, l.Last_Updated
FROM LEADERBOARD l
JOIN STUDENT s ON l.Student_ID = s.Student_ID
ORDER BY l.`Rank`;

SELECT s.Name, r.Title AS Roadmap_Title
FROM STUDENT_ROADMAP sr
JOIN STUDENT s ON sr.Student_ID = s.Student_ID
JOIN ROADMAP r ON sr.Roadmap_ID = r.Roadmap_ID;

SELECT q.Title AS Quest_Title, c.Problem_Statement,
       c.Difficulty, c.XP_Value
FROM CODING_CHALLENGE c
JOIN QUEST q ON c.Quest_ID = q.Quest_ID;

SELECT qc.Completion_ID, s.Student_ID, q.Quest_ID,
       qc.Completion_Status
FROM QUEST_COMPLETION qc
JOIN STUDENT s ON qc.Student_ID = s.Student_ID
JOIN QUEST q ON qc.Quest_ID = q.Quest_ID;

SHOW TABLES;
DESCRIBE STUDENT;
DESCRIBE QUEST_COMPLETION;
DESCRIBE QUESTION_OPTION;

SELECT * FROM STUDENT;
SELECT * FROM QUEST;
SELECT * FROM QUEST_COMPLETION;
SELECT * FROM LEADERBOARD;

SELECT COUNT(*) AS Invalid_Completion_References
FROM QUEST_COMPLETION qc
LEFT JOIN STUDENT s ON qc.Student_ID = s.Student_ID
LEFT JOIN QUEST q ON qc.Quest_ID = q.Quest_ID
WHERE s.Student_ID IS NULL OR q.Quest_ID IS NULL;