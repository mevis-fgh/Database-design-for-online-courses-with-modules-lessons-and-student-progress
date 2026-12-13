CREATE OR REPLACE FUNCTION online_courses.enroll_student(
    p_student_id INT,
    p_course_id INT,
    p_payment_status VARCHAR(20) DEFAULT 'pending'
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_record_id INT;
BEGIN
    PERFORM 1
    FROM online_courses.student
    WHERE StudentID = p_student_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student with ID % does not exist', p_student_id;
    END IF;

    PERFORM 1
    FROM online_courses.course
    WHERE CourseID = p_course_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Course with ID % does not exist', p_course_id;
    END IF;

    IF p_payment_status IS NULL THEN
        RAISE EXCEPTION 'Payment status cannot be NULL';
    END IF;

    PERFORM pg_advisory_xact_lock(p_student_id, p_course_id);

    SELECT RecordID
    INTO v_record_id
    FROM online_courses.record
    WHERE StudentID = p_student_id
      AND CourseID = p_course_id
    LIMIT 1;

    IF FOUND THEN
        RETURN v_record_id;
    END IF;

    INSERT INTO online_courses.record (
        StudentID,
        CourseID,
        Enrollment_date,
        Payment_status
    )
    VALUES (
        p_student_id,
        p_course_id,
        NOW(),
        p_payment_status
    )
    RETURNING RecordID INTO v_record_id;

    RETURN v_record_id;
END;
$$;


CREATE OR REPLACE FUNCTION online_courses.submit_task(
    p_student_id INT,
    p_task_id INT,
    p_completion_file JSON
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_module_id INT;
    v_course_id INT;
BEGIN
    PERFORM 1
    FROM online_courses.student
    WHERE StudentID = p_student_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student with ID % does not exist', p_student_id;
    END IF;

    SELECT ModuleID
    INTO v_module_id
    FROM online_courses.task_description
    WHERE TaskID = p_task_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Task with ID % does not exist', p_task_id;
    END IF;

    IF p_completion_file IS NULL THEN
        RAISE EXCEPTION 'Completion file cannot be NULL';
    END IF;

    SELECT CourseID
    INTO v_course_id
    FROM online_courses.module
    WHERE ModuleID = v_module_id;

    PERFORM 1
    FROM online_courses.record
    WHERE StudentID = p_student_id
      AND CourseID = v_course_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Student % is not enrolled in the course',
            p_student_id;
    END IF;

    INSERT INTO online_courses.task_check (
        TaskID,
        StudentID,
        Date,
        Completion_file
    )
    VALUES (
        p_task_id,
        p_student_id,
        NOW(),
        p_completion_file
    )
    ON CONFLICT (TaskID, StudentID)
    DO UPDATE SET
        Date = NOW(),
        Completion_file = EXCLUDED.Completion_file;

    RETURN p_task_id;
END;
$$;


CREATE OR REPLACE FUNCTION online_courses.get_course_progress(
    p_student_id INT,
    p_course_id INT
)
RETURNS TABLE (
    total_tasks BIGINT,
    submitted_tasks BIGINT,
    completion_percent NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    PERFORM 1
    FROM online_courses.student
    WHERE StudentID = p_student_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student with ID % does not exist', p_student_id;
    END IF;

    PERFORM 1
    FROM online_courses.course
    WHERE CourseID = p_course_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Course with ID % does not exist', p_course_id;
    END IF;

    RETURN QUERY
    SELECT
        COUNT(td.TaskID)::BIGINT,
        COUNT(tc.TaskID)::BIGINT,
        CASE
            WHEN COUNT(td.TaskID) = 0 THEN 0::NUMERIC
            ELSE ROUND(
                COUNT(tc.TaskID) * 100.0 / COUNT(td.TaskID),
                2
            )
        END
    FROM online_courses.module m
    JOIN online_courses.task_description td
        ON td.ModuleID = m.ModuleID
    LEFT JOIN online_courses.task_check tc
        ON tc.TaskID = td.TaskID
       AND tc.StudentID = p_student_id
    WHERE m.CourseID = p_course_id;
END;
$$;


CREATE OR REPLACE FUNCTION online_courses.is_module_completed(
    p_student_id INT,
    p_module_id INT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_course_id INT;
    v_total_tasks INT;
BEGIN
    PERFORM 1
    FROM online_courses.student
    WHERE StudentID = p_student_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student with ID % does not exist', p_student_id;
    END IF;

    SELECT CourseID
    INTO v_course_id
    FROM online_courses.module
    WHERE ModuleID = p_module_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Module with ID % does not exist', p_module_id;
    END IF;

    PERFORM 1
    FROM online_courses.record
    WHERE StudentID = p_student_id
      AND CourseID = v_course_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Student % is not enrolled in this course',
            p_student_id;
    END IF;

    SELECT COUNT(*)
    INTO v_total_tasks
    FROM online_courses.task_description
    WHERE ModuleID = p_module_id;

    IF v_total_tasks = 0 THEN
        RETURN FALSE;
    END IF;

    RETURN NOT EXISTS (
        SELECT 1
        FROM online_courses.task_description td
        WHERE td.ModuleID = p_module_id
          AND NOT EXISTS (
              SELECT 1
              FROM online_courses.task_check tc
              WHERE tc.TaskID = td.TaskID
                AND tc.StudentID = p_student_id
          )
    );
END;
$$;

CREATE OR REPLACE FUNCTION online_courses.issue_certificate(
    p_student_id INT,
    p_course_id INT,
    p_certificate_scan JSON
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_progress_id INT;
    v_certificate_id INT;
    v_total_tasks INT;
BEGIN
    PERFORM 1
    FROM online_courses.student
    WHERE StudentID = p_student_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student with ID % does not exist', p_student_id;
    END IF;

    PERFORM 1
    FROM online_courses.course
    WHERE CourseID = p_course_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Course with ID % does not exist', p_course_id;
    END IF;

    IF p_certificate_scan IS NULL THEN
        RAISE EXCEPTION 'Certificate scan cannot be NULL';
    END IF;

    PERFORM pg_advisory_xact_lock(p_student_id, p_course_id);

    PERFORM 1
    FROM online_courses.record
    WHERE StudentID = p_student_id
      AND CourseID = p_course_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Student % is not enrolled in this course',
            p_student_id;
    END IF;

    SELECT c.CertificateID
    INTO v_certificate_id
    FROM online_courses.certificate c
    JOIN online_courses.progress p
        ON p.ProgressID = c.ProgressID
    WHERE p.StudentID = p_student_id
      AND c.CourseID = p_course_id
    LIMIT 1;

    IF FOUND THEN
        RETURN v_certificate_id;
    END IF;

    SELECT COUNT(td.TaskID)
    INTO v_total_tasks
    FROM online_courses.module m
    JOIN online_courses.task_description td
        ON td.ModuleID = m.ModuleID
    WHERE m.CourseID = p_course_id;

    IF v_total_tasks = 0 THEN
        RAISE EXCEPTION 'Course has no tasks';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM online_courses.module m
        JOIN online_courses.task_description td
            ON td.ModuleID = m.ModuleID
        WHERE m.CourseID = p_course_id
          AND NOT EXISTS (
              SELECT 1
              FROM online_courses.task_check tc
              WHERE tc.TaskID = td.TaskID
                AND tc.StudentID = p_student_id
          )
    ) THEN
        RAISE EXCEPTION
            'Student has not completed all course tasks';
    END IF;

    SELECT ProgressID
    INTO v_progress_id
    FROM online_courses.progress
    WHERE StudentID = p_student_id
    ORDER BY ProgressID
    LIMIT 1;

    IF NOT FOUND THEN
        INSERT INTO online_courses.progress (StudentID)
        VALUES (p_student_id)
        RETURNING ProgressID INTO v_progress_id;
    END IF;

    INSERT INTO online_courses.certificate (
        ProgressID,
        CourseID,
        Date,
        Certificate_scan
    )
    VALUES (
        v_progress_id,
        p_course_id,
        NOW(),
        p_certificate_scan
    )
    RETURNING CertificateID INTO v_certificate_id;

    RETURN v_certificate_id;
END;
$$;
