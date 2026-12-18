USE evocore;

DROP PROCEDURE IF EXISTS sp_cursor_student_xp_report;
DELIMITER $$
CREATE PROCEDURE sp_cursor_student_xp_report()
BEGIN
    DECLARE v_done         INT DEFAULT 0;
    DECLARE v_student_id   INT;
    DECLARE v_student_name VARCHAR(100);
    DECLARE v_total_xp     INT DEFAULT 0;

    DECLARE cur_students CURSOR FOR
        SELECT Student_ID, Name FROM STUDENT ORDER BY Student_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_student_xp_report;
    CREATE TEMPORARY TABLE tmp_student_xp_report (
        Student_ID   INT,
        Student_Name VARCHAR(100),
        Total_XP     INT
    );

    OPEN cur_students;
    student_loop: LOOP
        FETCH cur_students INTO v_student_id, v_student_name;
        IF v_done = 1 THEN
            LEAVE student_loop;
        END IF;

        SELECT COALESCE(SUM(XP_Earned), 0)
          INTO v_total_xp
          FROM QUEST_COMPLETION
         WHERE Student_ID = v_student_id
           AND Completion_Status = 'Completed';

        INSERT INTO tmp_student_xp_report
        VALUES (v_student_id, v_student_name, v_total_xp);
    END LOOP;
    CLOSE cur_students;

    SELECT Student_ID, Student_Name, Total_XP
      FROM tmp_student_xp_report
     ORDER BY Total_XP DESC, Student_ID;
END$$
DELIMITER ;

DROP PROCEDURE IF EXISTS sp_cursor_refresh_leaderboard;
DELIMITER $$
CREATE PROCEDURE sp_cursor_refresh_leaderboard()
BEGIN
    DECLARE v_done       INT DEFAULT 0;
    DECLARE v_student_id INT;
    DECLARE v_total_xp   INT DEFAULT 0;

    DECLARE cur_leaderboard CURSOR FOR
        SELECT Student_ID FROM LEADERBOARD ORDER BY Student_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    OPEN cur_leaderboard;
    leaderboard_loop: LOOP
        FETCH cur_leaderboard INTO v_student_id;
        IF v_done = 1 THEN
            LEAVE leaderboard_loop;
        END IF;

        SELECT COALESCE(SUM(XP_Earned), 0)
          INTO v_total_xp
          FROM QUEST_COMPLETION
         WHERE Student_ID = v_student_id
           AND Completion_Status = 'Completed';

        UPDATE LEADERBOARD
           SET Total_XP = v_total_xp,
               Last_Updated = CURDATE()
         WHERE Student_ID = v_student_id;
    END LOOP;
    CLOSE cur_leaderboard;

    UPDATE LEADERBOARD l
      JOIN (SELECT Student_ID,
                   RANK() OVER (ORDER BY Total_XP DESC) AS new_rank
              FROM LEADERBOARD) r
        ON l.Student_ID = r.Student_ID
       SET l.`Rank` = r.new_rank;

    SELECT Student_ID, `Rank`, Total_XP, Last_Updated
      FROM LEADERBOARD
     ORDER BY `Rank`;
END$$
DELIMITER ;

DROP PROCEDURE IF EXISTS sp_complete_quest;
DELIMITER $$
CREATE PROCEDURE sp_complete_quest(
    IN  p_student_id INT,
    IN  p_quest_id   INT,
    IN  p_score      DECIMAL(5,2),
    OUT p_result     VARCHAR(200)
)
BEGIN
    DECLARE v_xp      INT DEFAULT 0;
    DECLARE v_coins   INT DEFAULT 0;
    DECLARE v_count   INT DEFAULT 0;
    DECLARE v_next_id INT DEFAULT 1;
    DECLARE v_msg     TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_result = CONCAT('Error: ', v_msg);
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_count FROM STUDENT WHERE Student_ID = p_student_id;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_count FROM QUEST WHERE Quest_ID = p_quest_id;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quest does not exist.';
    END IF;

    IF p_score IS NULL OR p_score < 0 OR p_score > 100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score must be between 0 and 100.';
    END IF;

    SELECT XP_Value, Coin_Value
      INTO v_xp, v_coins
      FROM QUEST
     WHERE Quest_ID = p_quest_id;

    SELECT COALESCE(MAX(Completion_ID), 0) + 1
      INTO v_next_id
      FROM QUEST_COMPLETION;

    INSERT INTO QUEST_COMPLETION
        (Completion_ID, Student_ID, Quest_ID, Completion_Status,
         Completion_Date, Score, XP_Earned, Coins_Earned)
    VALUES
        (v_next_id, p_student_id, p_quest_id, 'Completed',
         CURDATE(), p_score, v_xp, v_coins)
    ON DUPLICATE KEY UPDATE
        Completion_Status = 'Completed',
        Completion_Date   = CURDATE(),
        Score             = p_score,
        XP_Earned         = v_xp,
        Coins_Earned      = v_coins;

    UPDATE LEADERBOARD
       SET Total_XP = (SELECT COALESCE(SUM(XP_Earned), 0)
                         FROM QUEST_COMPLETION
                        WHERE Student_ID = p_student_id
                          AND Completion_Status = 'Completed'),
           Last_Updated = CURDATE()
     WHERE Student_ID = p_student_id;

    COMMIT;
    SET p_result = 'Success: quest completion saved.';
END$$
DELIMITER ;

DROP PROCEDURE IF EXISTS sp_assign_roadmap;
DELIMITER $$
CREATE PROCEDURE sp_assign_roadmap(
    IN  p_student_id INT,
    IN  p_roadmap_id INT,
    OUT p_result     VARCHAR(200)
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_msg   TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        SET p_result = CONCAT('Error: ', v_msg);
    END;

    SELECT COUNT(*) INTO v_count FROM STUDENT WHERE Student_ID = p_student_id;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_count FROM ROADMAP WHERE Roadmap_ID = p_roadmap_id;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Roadmap does not exist.';
    END IF;

    INSERT IGNORE INTO STUDENT_ROADMAP (Student_ID, Roadmap_ID)
    VALUES (p_student_id, p_roadmap_id);

    IF ROW_COUNT() = 0 THEN
        SET p_result = 'Student is already assigned to this roadmap.';
    ELSE
        SET p_result = 'Roadmap assigned successfully.';
    END IF;
END$$
DELIMITER ;

DROP FUNCTION IF EXISTS fn_student_total_xp;
DELIMITER $$
CREATE FUNCTION fn_student_total_xp(p_student_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_total_xp INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION RETURN NULL;

    SELECT COALESCE(SUM(XP_Earned), 0)
      INTO v_total_xp
      FROM QUEST_COMPLETION
     WHERE Student_ID = p_student_id
       AND Completion_Status = 'Completed';

    RETURN v_total_xp;
END$$
DELIMITER ;

DROP FUNCTION IF EXISTS fn_quest_completion_percentage;
DELIMITER $$
CREATE FUNCTION fn_quest_completion_percentage(p_quest_id INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_total_students     INT DEFAULT 0;
    DECLARE v_completed_students INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION RETURN NULL;

    SELECT COUNT(*) INTO v_total_students FROM STUDENT;

    SELECT COUNT(*) INTO v_completed_students
      FROM QUEST_COMPLETION
     WHERE Quest_ID = p_quest_id
       AND Completion_Status = 'Completed';

    IF v_total_students = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND((v_completed_students / v_total_students) * 100, 2);
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS trg_validate_quest_completion;
DELIMITER $$
CREATE TRIGGER trg_validate_quest_completion
BEFORE INSERT ON QUEST_COMPLETION
FOR EACH ROW
BEGIN
    DECLARE v_quest_xp    INT DEFAULT 0;
    DECLARE v_quest_coins INT DEFAULT 0;
    DECLARE v_found       INT DEFAULT 1;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    IF NEW.Score IS NOT NULL AND (NEW.Score < 0 OR NEW.Score > 100) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score must be between 0 and 100.';
    END IF;

    IF NEW.XP_Earned < 0 OR NEW.Coins_Earned < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'XP and coins cannot be negative.';
    END IF;

    SELECT XP_Value, Coin_Value
      INTO v_quest_xp, v_quest_coins
      FROM QUEST
     WHERE Quest_ID = NEW.Quest_ID;

    IF v_found = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quest does not exist.';
    END IF;

    IF NEW.XP_Earned > v_quest_xp OR NEW.Coins_Earned > v_quest_coins THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Awarded XP or coins cannot exceed quest values.';
    END IF;

    IF NEW.Completion_Status = 'Completed' AND NEW.Completion_Date IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Completed quest must have a completion date.';
    END IF;
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS trg_sync_leaderboard_after_completion_update;
DELIMITER $$
CREATE TRIGGER trg_sync_leaderboard_after_completion_update
AFTER UPDATE ON QUEST_COMPLETION
FOR EACH ROW
BEGIN
    UPDATE LEADERBOARD
       SET Total_XP = (SELECT COALESCE(SUM(XP_Earned), 0)
                         FROM QUEST_COMPLETION
                        WHERE Student_ID = NEW.Student_ID
                          AND Completion_Status = 'Completed'),
           Last_Updated = CURDATE()
     WHERE Student_ID = NEW.Student_ID;

    IF OLD.Student_ID <> NEW.Student_ID THEN
        UPDATE LEADERBOARD
           SET Total_XP = (SELECT COALESCE(SUM(XP_Earned), 0)
                             FROM QUEST_COMPLETION
                            WHERE Student_ID = OLD.Student_ID
                              AND Completion_Status = 'Completed'),
               Last_Updated = CURDATE()
         WHERE Student_ID = OLD.Student_ID;
    END IF;
END$$
DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = DATABASE();
SHOW FUNCTION STATUS  WHERE Db = DATABASE();
SHOW TRIGGERS;

CALL sp_cursor_student_xp_report();

CALL sp_cursor_refresh_leaderboard();

SET @result = '';
CALL sp_complete_quest(1002, 2002, 85.00, @result);
SELECT @result AS Procedure_Result;
SELECT * FROM QUEST_COMPLETION WHERE Student_ID = 1002 AND Quest_ID = 2002;
SELECT * FROM LEADERBOARD ORDER BY `Rank`;

CALL sp_complete_quest(9999, 2001, 80, @result);
SELECT @result;
CALL sp_complete_quest(1001, 9999, 80, @result);
SELECT @result;
CALL sp_complete_quest(1001, 2001, 150, @result);
SELECT @result;

CALL sp_assign_roadmap(1001, 100, @result);
SELECT @result AS Procedure_Result;
CALL sp_assign_roadmap(1001, 999, @result);
SELECT @result AS Procedure_Result;

SELECT fn_student_total_xp(1001) AS Total_XP;
SELECT Student_ID, Name, fn_student_total_xp(Student_ID) AS Total_XP FROM STUDENT;
SELECT fn_quest_completion_percentage(2001) AS Completion_Percentage;
SELECT Quest_ID, Title, fn_quest_completion_percentage(Quest_ID) AS Completion_Percentage FROM QUEST;

INSERT INTO QUEST_COMPLETION
(Completion_ID, Student_ID, Quest_ID, Completion_Status, Completion_Date, Score, XP_Earned, Coins_Earned)
VALUES (6010, 1001, 2002, 'Completed', CURDATE(), 85.00, 80, 15);

UPDATE QUEST_COMPLETION
   SET Score = 92.00, XP_Earned = 50
 WHERE Student_ID = 1001 AND Quest_ID = 2001;

SELECT Student_ID, Total_XP, Last_Updated FROM LEADERBOARD WHERE Student_ID = 1001;