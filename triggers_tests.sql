INSERT INTO online_courses.task_check (TaskID, StudentID, Date, Completion_file)
VALUES (5, 10, '2025-02-15 18:00:00+05:00', '{"file_name":"tatyana_pavlova_t5.zip","size_mb":2.1,"format":"zip"}');



-- trg_validate_rate
INSERT INTO online_courses.rate (TaskID, StudentID, CreatorID, ProgressID, Score, Comment, Rate_date)
VALUES (5, 10, 1, 10, 90, 'попытка оценить чужой курс', '2025-02-16 12:00:00+05:00');

INSERT INTO online_courses.rate (TaskID, StudentID, CreatorID, ProgressID, Score, Comment, Rate_date)
VALUES (5, 10, 2, 10, 90, 'оценка раньше даты сдачи', '2025-02-10 12:00:00+05:00');

INSERT INTO online_courses.rate (TaskID, StudentID, CreatorID, ProgressID, Score, Comment, Rate_date)
VALUES (5, 10, 2, 1, 90, 'чужой ProgressID', '2025-02-16 12:00:00+05:00');



-- trg_auto_certificate
INSERT INTO online_courses.rate (TaskID, StudentID, CreatorID, ProgressID, Score, Comment, Rate_date)
VALUES 
    (4, 10, 2, 10, 94, 'четатам', '2025-02-09 14:00:00+05:00'),
    (5, 10, 2, 10, 96, 'четатам', '2025-02-16 15:30:00+05:00');
-- создался сертификат
SELECT * FROM online_courses.certificate WHERE ProgressID = 10 AND CourseID = 2;



-- trg_validate_feedback
INSERT INTO online_courses.feedback (StudentID, CreatorID, CourseID, Text)
VALUES (1, 1, 9, 'попытка оставить отзыв на неоплаченный курс');

INSERT INTO online_courses.feedback (StudentID, CreatorID, CourseID, Text)
VALUES (17, 3, 6, 'отзыв с неверным ID преподавателя');

INSERT INTO online_courses.feedback (StudentID, CreatorID, CourseID, Text)
VALUES (17, 5, 6, 'всё сработало');
