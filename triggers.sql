CREATE OR REPLACE FUNCTION online_courses.validate_rate()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    course_creator_id INT;
    submission_date TIMESTAMPTZ;
    progress_student INT;
BEGIN
    SELECT StudentID
    INTO progress_student
    FROM online_courses.progress
    WHERE ProgressID = NEW.ProgressID;

    IF progress_student IS DISTINCT FROM NEW.StudentID THEN
        RAISE EXCEPTION 'ProgressID % does not belong to StudentID %', NEW.ProgressID, NEW.StudentID;
    END IF;

    SELECT c.CreatorID
    INTO course_creator_id
    FROM online_courses.task_description td
    JOIN online_courses.module m ON td.ModuleID = m.ModuleID
    JOIN online_courses.course c ON m.CourseID = c.CourseID
    WHERE td.TaskID = NEW.TaskID;

    IF course_creator_id IS DISTINCT FROM NEW.CreatorID THEN
        RAISE EXCEPTION 'Creator % is not the author of the course for TaskID %', NEW.CreatorID, NEW.TaskID;
    END IF;

    SELECT Date
    INTO submission_date
    FROM online_courses.task_check
    WHERE TaskID = NEW.TaskID AND StudentID = NEW.StudentID;

    IF NEW.Rate_date < submission_date THEN
        RAISE EXCEPTION 'Rate date (%) cannot be earlier than submission date (%)', NEW.Rate_date, submission_date;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_rate ON online_courses.rate;

CREATE TRIGGER trg_validate_rate
BEFORE INSERT OR UPDATE ON online_courses.rate
FOR EACH ROW
EXECUTE FUNCTION online_courses.validate_rate();


CREATE OR REPLACE FUNCTION online_courses.auto_certificate()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    course_id INT;
    total_tasks INT;
    passed_tasks INT;
    avg_score NUMERIC(5,2);
    cert_exists BOOLEAN;
BEGIN
    IF NEW.Score < 60 THEN
        RETURN NEW;
    END IF;

    SELECT m.CourseID
    INTO course_id
    FROM online_courses.task_description td
    JOIN online_courses.module m ON td.ModuleID = m.ModuleID
    WHERE td.TaskID = NEW.TaskID;

    SELECT EXISTS (
        SELECT 1
        FROM online_courses.certificate
        WHERE ProgressID = NEW.ProgressID AND CourseID = course_id
    ) INTO cert_exists;

    IF cert_exists THEN
        RETURN NEW;
    END IF;

    SELECT COUNT(td.TaskID)
    INTO total_tasks
    FROM online_courses.task_description td
    JOIN online_courses.module m ON td.ModuleID = m.ModuleID
    WHERE m.CourseID = course_id;

    SELECT COUNT(DISTINCT r.TaskID), AVG(r.Score)
    INTO passed_tasks, avg_score
    FROM online_courses.rate r
    JOIN online_courses.task_description td ON r.TaskID = td.TaskID
    JOIN online_courses.module m ON td.ModuleID = m.ModuleID
    WHERE r.StudentID = NEW.StudentID AND m.CourseID = course_id AND r.Score >= 60;

    IF total_tasks > 0 AND passed_tasks = total_tasks THEN
        INSERT INTO online_courses.certificate (ProgressID, CourseID, Date, Certificate_scan)
        VALUES (NEW.ProgressID, course_id, NEW.Rate_date,
            json_build_object(
                'cert_number', 'CERT-' || EXTRACT(YEAR FROM NEW.Rate_date) || '-' || course_id || '-' || NEW.StudentID,
                'average_score', avg_score,
                'honors', (avg_score >= 90)
            )
        );
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_auto_certificate ON online_courses.rate;

CREATE TRIGGER trg_auto_certificate
AFTER INSERT OR UPDATE OF Score ON online_courses.rate
FOR EACH ROW
EXECUTE FUNCTION online_courses.auto_certificate();


CREATE OR REPLACE FUNCTION online_courses.validate_feedback()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    real_creator_id INT;
    is_paid BOOLEAN;
BEGIN
    SELECT CreatorID
    INTO real_creator_id
    FROM online_courses.course
    WHERE CourseID = NEW.CourseID;

    IF real_creator_id IS DISTINCT FROM NEW.CreatorID THEN
        RAISE EXCEPTION 'CreatorID % does not match the author of CourseID %', NEW.CreatorID, NEW.CourseID;
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM online_courses.record
        WHERE StudentID = NEW.StudentID AND CourseID = NEW.CourseID AND Payment_status = 'paid'
    ) INTO is_paid;

    IF NOT is_paid THEN
        RAISE EXCEPTION 'Student % has not paid for CourseID %', NEW.StudentID, NEW.CourseID;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_feedback ON online_courses.feedback;

CREATE TRIGGER trg_validate_feedback
BEFORE INSERT OR UPDATE ON online_courses.feedback
FOR EACH ROW
EXECUTE FUNCTION online_courses.validate_feedback();