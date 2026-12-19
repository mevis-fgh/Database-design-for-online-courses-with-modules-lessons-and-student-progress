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
    WHERE StudentID=student_id AND CourseID=kurs_id
    LIMIT 1;
    IF gotov IS NOT NULL THEN
        RETURN gotov;
    END IF;
    INSERT INTO online_courses.record (StudentID, CourseID, Enrollment_date, Payment_status)
    VALUES (student_id, kurs_id,NOW(),oplata)
    RETURNING RecordID INTO gotov;
    RETURN gotov;
END;
$$;






-- сдать задание функция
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
BEGIN
    SELECT 1 INTO est_zapis
    FROM online_courses.record r
    JOIN online_courses.module m ON m.CourseID=r.CourseID
    JOIN online_courses.task_description td ON td.ModuleID=m.ModuleID
    WHERE r.StudentID = student_id AND td.TaskID=zadanie_id
    LIMIT 1;
    IF est_zapis IS NULL THEN
        RAISE EXCEPTION 'student ne zapisan na kurs';
    END IF;
    INSERT INTO online_courses.task_check (TaskID, StudentID, Date, Completion_file)
    VALUES (zadanie_id, student_id, NOW(), fayl)
    ON CONFLICT (TaskID, StudentID)
    DO UPDATE SET Date = NOW(), Completion_file = EXCLUDED.Completion_file;
    RETURN zadanie_id;
END;
$$;




-- процент сданых заданий по курсу
CREATE OR REPLACE FUNCTION online_courses.progress_po_kursu(
    student_id INT,
    kurs_id INT
)
RETURNS NUMERIC
LANGUAGE sql
AS $$
    SELECT CASE
               WHEN COUNT(td.TaskID)=0 THEN 0.0
               ELSE ROUND(COUNT(DISTINCT tc.TaskID)*100.0/COUNT(td.TaskID),2)
           END
    FROM online_courses.module m
    JOIN online_courses.task_description td ON td.ModuleID=m.ModuleID
    LEFT JOIN online_courses.task_check tc
        ON tc.TaskID =td.TaskID AND tc.StudentID=student_id
    WHERE m.CourseID= kurs_id;
$$;



-- закрыт ли модуль
CREATE OR REPLACE FUNCTION online_courses.modul_zakryt(
    student_id INT,
    modul_id INT
)
RETURNS BOOLEAN
LANGUAGE sql
AS $$
    SELECT NOT EXISTS (
        SELECT 1
        FROM online_courses.task_description td
        WHERE td.ModuleID=modul_id
          AND NOT EXISTS (
              SELECT 1
              FROM online_courses.task_check tc
              WHERE tc.TaskID = td.TaskID
                AND tc.StudentID = student_id
          )
    );
$$;




-- сертификат
CREATE OR REPLACE FUNCTION online_courses.vydat_sertifikat(
    student_id INT,
    kurs_id INT,
    skan JSON
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    progress_id INT;
    sert_id INT;
BEGIN
    SELECT c.CertificateID INTO sert_id
    FROM online_courses.certificate c
    JOIN online_courses.progress p ON p.ProgressID = c.ProgressID
    WHERE p.StudentID = student_id AND c.CourseID = kurs_id
    LIMIT 1;
    IF sert_id IS NOT NULL THEN
        RETURN sert_id;
    END IF;
    IF EXISTS (
        SELECT 1
        FROM online_courses.module m
        JOIN online_courses.task_description td ON td.ModuleID = m.ModuleID
        WHERE m.CourseID = kurs_id
          AND NOT EXISTS (
              SELECT 1
              FROM online_courses.task_check tc
              WHERE tc.TaskID = td.TaskID AND tc.StudentID = student_id
          )
    ) THEN
        RAISE EXCEPTION 'ne vse zadaniya sdal';
    END IF;
    SELECT ProgressID INTO progress_id
    FROM online_courses.progress
    WHERE StudentID = student_id
    LIMIT 1;
    IF progress_id IS NULL THEN
        INSERT INTO online_courses.progress (StudentID)
        VALUES (student_id)
        RETURNING ProgressID INTO progress_id;
    END IF;

    INSERT INTO online_courses.certificate (ProgressID, CourseID, Date, Certificate_scan)
    VALUES (progress_id, kurs_id, NOW(), skan)
    RETURNING CertificateID INTO sert_id;
    RETURN sert_id;
END;
$$;
