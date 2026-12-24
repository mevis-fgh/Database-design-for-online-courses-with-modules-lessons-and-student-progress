CREATE INDEX idx_feedback_course_id ON online_courses.feedback(CourseID);

CREATE INDEX idx_course_cost ON online_courses.course(Cost);

CREATE INDEX idx_module_course_id ON online_courses.module(CourseID);
CREATE INDEX idx_task_description_module_id ON online_courses.task_description(ModuleID);
CREATE INDEX idx_record_student_id_course_id ON online_courses.record(StudentID, CourseID);
