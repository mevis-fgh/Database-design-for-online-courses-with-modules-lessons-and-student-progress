--1 количество студентов на каждом курсе
SELECT a.Title AS course, COUNT(b.StudentID) AS student
FROM online_courses.course a 
LEFT JOIN online_courses.record b ON b.CourseID = a.CourseID
GROUP BY a.CourseID, a.Title
ORDER BY student DESC;

--2 курсы без обратной сввязи
SELECT a.CourseID,a.Title
FROM online_courses.course a
LEFT JOIN online_courses.feedback b ON b.CourseID = a.CourseID
WHERE b.FeedbackID IS NULL;

--3 все отзывы студента
SELECT s.First_name || ' ' || s.Last_name AS student,c.Title AS course, f.Text AS rewiew
FROM online_courses.feedback f
JOIN online_courses.student s ON s.StudentID = f.StudentID
JOIN online_courses.course c ON c.CourseID = f.CourseID
ORDER BY f.FeedbackId;

--4 средний балл по каждому заданию
SELECT td.Title AS task, ROUND(AVG(rt.Score), 2) AS averauge_score
FROM online_courses.task_description td
JOIN online_courses.rate rt ON rt.TaskID = td.TaskID
GROUP BY td.TaskID, td.Title;

--5 курсы дороже средней цены 
SELECT Title AS course, Cost AS costs
FROM online_courses.course
WHERE Cost > (SELECT AVG(Cost) FROM online_courses.course)
ORDER BY Cost DESC;

--6 количество модулей в каждом курсе 
SELECT c.Title AS course,COUNT(m.ModuleID) AS module
FROM online_courses.course c
LEFT JOIN online_courses.module m ON m.CourseID = c.CourseID
GROUP BY c.CourseID, c.Title
ORDER BY module DESC;

-- 7 количество уроков в каждом курсе
SELECT c.Title AS course, COUNT(l.LessonID) AS lessons
FROM online_courses.course c
LEFT JOIN online_courses.module m ON m.CourseID = c.CourseID
LEFT JOIN online_courses.lesson l ON l.ModuleID = m.ModuleID
GROUP BY c.CourseID, c.Title
ORDER BY lessons DESC;

-- 8 количество курсов у каждого студента
SELECT s.StudentID, s.First_name || ' ' || s.Last_name AS student,
       COUNT(r.CourseID) AS courses
FROM online_courses.student s
LEFT JOIN online_courses.record r ON r.StudentID = s.StudentID
GROUP BY s.StudentID, s.First_name, s.Last_name
ORDER BY courses DESC;

-- 9 количество сертификатов у каждого студента
SELECT s.StudentID, s.First_name || ' ' || s.Last_name AS student,
       COUNT(cert.CertificateID) AS certificates
FROM online_courses.student s
LEFT JOIN online_courses.progress p     ON p.StudentID    = s.StudentID
LEFT JOIN online_courses.certificate cert ON cert.ProgressID = p.ProgressID
GROUP BY s.StudentID, s.First_name, s.Last_name
ORDER BY certificates DESC;

-- 10 срелняя длина отзыва за каждый курс
SELECT c.Title AS course, ROUND(AVG(LENGTH(f.Text)), 1) AS averauge_score
FROM online_courses.feedback f
JOIN online_courses.course c ON c.CourseID = f.CourseID
GROUP BY c.CourseID, c.Title
ORDER BY averauge_score DESC;

--11 первая и последняя дата записи на курс для каждого студента
SELECT s.StudentID, s.First_name || ' ' || s.Last_name AS student,
       MIN(r.Enrollment_date) AS first_enrollment,
       MAX(r.Enrollment_date) AS second_enrollment
FROM online_courses.student s
JOIN online_courses.record r ON r.StudentID = s.StudentID
GROUP BY s.StudentID, s.First_name, s.Last_name
ORDER BY first_enrollment;

-- 12c средний балл студента за модуль
SELECT s.StudentID, s.First_name || ' ' || s.Last_name AS student, m.ModuleID, m.Title AS module,
       ROUND(AVG(rt.Score), 2) AS averauge_score
FROM online_courses.student s
JOIN online_courses.rate rt ON rt.StudentID = s.StudentID
JOIN online_courses.task_description td ON td.TaskID = rt.TaskID
JOIN online_courses.module m ON m.ModuleID = td.ModuleID
GROUP BY s.StudentID, s.First_name, s.Last_name, m.ModuleID, m.Title
ORDER BY student, module;

-- 13 количество сданных заданий каким то учеником за какой то курс (первый студент и первый модуль для примера)
SELECT s.StudentID, s.First_name || ' ' || s.Last_name AS student, c.Title AS course,
       COUNT(DISTINCT tc.TaskID) AS complited_tasks
FROM online_courses.student s
JOIN online_courses.record r ON r.StudentID = s.StudentID
JOIN online_courses.course c ON c.CourseID = r.CourseID
JOIN online_courses.module m ON m.CourseID = c.CourseID
JOIN online_courses.task_description td ON td.ModuleID = m.ModuleID
JOIN online_courses.task_check tc ON tc.TaskID = td.TaskID AND tc.StudentID = s.StudentID
WHERE s.StudentID = 1 AND c.CourseID = 1
GROUP BY s.StudentID, s.First_name, s.Last_name, c.CourseID, c.Title;

--14 топ курсов по записям и выручке
SELECT a.Title, COUNT(b.recordID) AS enrollments, SUM(a.Cost) AS revenue,
    RANK() OVER (ORDER BY COUNT(b.RecordID) DESC) AS popularity_rank
FROM online_courses.course a
JOIN online_courses.record b ON a.courseID = b.courseID
GROUP BY a.CourseID, a.Title, a.Cost
ORDER BY popularity_rank
LIMIT 3;

--15 студенты выполнившие все задания конкретного модуля (тут для примера первый модуль)
SELECT a.StudentID, a.First_name, a.Last_name
FROM online_courses.student a  
WHERE NOT EXISTS (
    SELECT 1
    FROM online_courses.task_description tsk_d 
    JOIN online_courses.module m ON m.ModuleID = tsk_d.ModuleID
    WHERE m.ModuleID = 1
    AND NOT EXISTS ( 
        SELECT 1 FROM online_courses.task_check tch 
        WHERE tch.TaskID = tsk_d.TaskID AND tch.StudentID = a.StudentID
    )
);