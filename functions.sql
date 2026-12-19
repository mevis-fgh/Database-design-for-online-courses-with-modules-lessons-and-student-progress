-- запис на курс
CREATE OR REPLACE FUNCTION online_courses.zapisat_studenta(
    student_id INT,
    kurs_id INT,
    oplata VARCHAR(67) DEFAULT 'pending'
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    gotov INT;
BEGIN
    SELECT RecordID INTO gotov
    FROM online_courses.record
    WHERE StudentID=student_id AND CourseID=kurs_id;

    IF gotov IS NOT NULL THEN
        RETURN gotov;
    END IF;


    INSERT INTO online_courses.record(StudentID,CourseID,Enrollment_date, Payment_status)
    VALUES (student_id,kurs_id, NOW(),oplata);

    SELECT RecordID INTO gotov
    FROM online_courses.record
    WHERE StudentID=student_id AND CourseID=kurs_id;

    RETURN gotov;
END;
$$;


-- сдать задание
CREATE OR REPLACE FUNCTION online_courses.sdat_zadanie(
    student_id INT,
    zadanie_id INT,
    fayl JSON
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    est_zapis INT;
    est_sdacha INT;
BEGIN
    -- на курсе ли
    SELECT 1 INTO est_zapis
    FROM online_courses.record r
    JOIN online_courses.module m ON m.CourseID=r.CourseID
    JOIN online_courses.task_description td ON td.ModuleID=m.ModuleID
    WHERE r.StudentID=student_id AND td.TaskID=zadanie_id;

    IF est_zapis IS NULL THEN
        RAISE EXCEPTION 'student ne zapisan na kurs';
    END IF;

    SELECT 1 INTO est_sdacha
    FROM online_courses.task_check
    WHERE TaskID=zadanie_id AND StudentID=student_id;
    IF est_sdacha IS NULL THEN
        INSERT INTO online_courses.task_check (TaskID, StudentID,Date, Completion_file)
        VALUES (zadanie_id, student_id,NOW(), fayl);
    ELSE
        UPDATE online_courses.task_check
        SET Date=NOW(), Completion_file=fayl
        WHERE TaskID= zadanie_id AND StudentID=student_id;
    END IF;

    RETURN zadanie_id;
END;
$$;


-- сданные задания
CREATE OR REPLACE FUNCTION online_courses.progress_po_kursu(
    student_id INT,
    kurs_id INT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    vsego INT;
    sdano INT;
    rez NUMERIC;
BEGIN
    SELECT COUNT(*) INTO vsego
    FROM online_courses.module m
    JOIN online_courses.task_description td ON td.ModuleID = m.ModuleID
    WHERE m.CourseID = kurs_id;
    SELECT COUNT(*) INTO sdano
    FROM online_courses.task_check tc
    JOIN online_courses.task_description td ON td.TaskID = tc.TaskID
    JOIN online_courses.module m ON m.ModuleID = td.ModuleID
    WHERE tc.StudentID = student_id
      AND m.CourseID = kurs_id;
    IF vsego = 0 THEN
        rez := 0;
    ELSE
        rez := ROUND(sdano*100.0/vsego, 2);
    END IF;
    RETURN rez;
END;
$$;


-- закрыт ли модуль
CREATE OR REPLACE FUNCTION online_courses.modul_zakryt(
    student_id INT,
    modul_id INT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    est_dolgi INT;
BEGIN
    SELECT 1 INTO est_dolgi
    FROM online_courses.task_description td
    WHERE td.ModuleID=modul_id
      AND NOT EXISTS (
          SELECT 1
          FROM online_courses.task_check tc
          WHERE tc.TaskID=td.TaskID
            AND tc.StudentID=student_id
      );

    IF est_dolgi IS NULL THEN
        RETURN TRUE;
    ELSE
        RETURN FALSE;
    END IF;
END;
$$;


-- статистика по курсу
CREATE OR REPLACE FUNCTION online_courses.stat_kursa(
    kurs_id INT,
    OUT studentov INT,
    OUT moduley INT
)
AS $$
BEGIN
    SELECT COUNT(*) INTO studentov
    FROM online_courses.record
    WHERE CourseID = kurs_id;

    SELECT COUNT(*) INTO moduley
    FROM online_courses.module
    WHERE CourseID = kurs_id;
END;
$$ LANGUAGE plpgsql;
