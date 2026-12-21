--1 каталог курсов
CREATE VIEW online_courses.course_catalog AS
SELECT
    c.CourseID,
    c.Title AS course_title,
    c.Description AS course_description,
    c.Cost,
    c.CreatorID,
    cr.First_name || ' ' || cr.Last_name AS creator_name,
    COUNT(DISTINCT m.ModuleID) AS module_count,
    COUNT(DISTINCT l.LessonID) AS lesson_count,
    COUNT(DISTINCT td.TaskID) AS task_count
FROM online_courses.course c
LEFT JOIN online_courses.creator cr ON cr.CreatorID = c.CreatorID
LEFT JOIN online_courses.module m ON m.CourseID = c.CourseID
LEFT JOIN online_courses.lesson l ON l.ModuleID = m.ModuleID
LEFT JOIN online_courses.task_description td ON td.ModuleID = m.ModuleID
GROUP BY c.CourseID, c.Title, c.Description, c.Cost, c.CreatorID, cr.First_name, cr.Last_name;


--2 журнал записей студентов на курсы
CREATE VIEW online_courses.student_course_journal AS
SELECT
    r.RecordID,
    r.StudentID,
    s.First_name || ' ' || s.Last_name AS student_name,
    r.CourseID,
    c.Title AS course_title,
    c.Cost AS course_cost,
    r.Enrollment_date,
    r.Payment_status
FROM online_courses.record r
JOIN online_courses.student s ON s.StudentID = r.StudentID
JOIN online_courses.course c ON c.CourseID = r.CourseID;


--3 результат проверки заданий
CREATE VIEW online_courses.task_results AS
SELECT
    rt.RateID,
    rt.TaskID,
    rt.StudentID,
    s.First_name || ' ' || s.Last_name AS student_name,
    c.CourseID,
    c.Title AS course_title,
    m.Title AS module_title,
    td.Title AS task_title,
    rt.CreatorID AS creator_id,
    cr.First_name || ' ' || cr.Last_name AS reviewer_name,
    rt.Score,
    rt.Comment AS review_comment,
    rt.Rate_date
FROM online_courses.rate rt
JOIN online_courses.task_description td ON td.TaskID = rt.TaskID
JOIN online_courses.module m ON m.ModuleID = td.ModuleID
JOIN online_courses.course c ON c.CourseID = m.CourseID
JOIN online_courses.student s ON s.StudentID = rt.StudentID
LEFT JOIN online_courses.creator cr ON cr.CreatorID = rt.CreatorID;


--4 списрк сертификатов
CREATE VIEW online_courses.student_certificates AS
SELECT
    cert.CertificateID,
    p.StudentID,
    s.First_name || ' ' || s.Last_name AS student_name,
    cert.CourseID,
    c.Title AS course_title,
    cert.Date AS date
FROM online_courses.certificate cert
JOIN online_courses.progress p ON p.ProgressID = cert.ProgressID
JOIN online_courses.student s ON s.StudentID = p.StudentID
JOIN online_courses.course c ON c.CourseID = cert.CourseID;


--5 отзывы на курсы
CREATE VIEW online_courses.course_feedback AS
SELECT
    f.FeedbackID,
    f.CourseID,
    c.Title AS course_title,
    f.StudentID,
    s.First_name || ' ' || s.Last_name AS student_name,
    f.CreatorID,
    cr.First_name || ' ' || cr.Last_name AS creator_name,
    f.Text AS feedback_text
FROM online_courses.feedback f
JOIN online_courses.course c ON c.CourseID = f.CourseID
JOIN online_courses.student s ON s.StudentID = f.StudentID
JOIN online_courses.creator cr ON cr.CreatorID = f.CreatorID;




