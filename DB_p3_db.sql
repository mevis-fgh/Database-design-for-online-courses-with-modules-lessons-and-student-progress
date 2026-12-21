DROP SCHEMA online_courses CASCADE;
CREATE SCHEMA online_courses;
CREATE TABLE online_courses.creator (
    CreatorID SERIAL PRIMARY KEY,
    First_name VARCHAR(250) NOT NULL,
    Last_name VARCHAR(250) NOT NULL,
    Email VARCHAR(250) NOT NULL UNIQUE
        CONSTRAINT email_ok CHECK (Email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);
CREATE TABLE online_courses.course (
    CourseID SERIAL PRIMARY KEY,
    CreatorID INT REFERENCES online_courses.creator(CreatorID),
    Cost REAL NOT NULL
        CONSTRAINT cost_ok CHECK (Cost > 0),
    Title VARCHAR(250) NOT NULL,
    Description VARCHAR(250) NOT NULL
);
CREATE TABLE online_courses.module (
    ModuleID SERIAL PRIMARY KEY,
    CourseID INT REFERENCES online_courses.course(CourseID),
    Title VARCHAR(250) NOT NULL,
    Description VARCHAR(250) NOT NULL
);
CREATE TABLE online_courses.lesson (
    LessonID SERIAL PRIMARY KEY,
    ModuleID INT REFERENCES online_courses.module(ModuleID),
    Title VARCHAR(250) NOT NULL,
    Content JSON NOT NULL
);
CREATE TABLE online_courses.task_description (
    TaskID SERIAL PRIMARY KEY,
    ModuleID INT REFERENCES online_courses.module(ModuleID),
    Title VARCHAR(250) NOT NULL,
    Content JSON NOT NULL
);
CREATE TABLE online_courses.student (
    StudentID SERIAL PRIMARY KEY,
    First_name VARCHAR(250) NOT NULL,
    Last_name VARCHAR(250) NOT NULL,
    Email VARCHAR(250) NOT NULL
        CONSTRAINT email_ok CHECK (Email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    Registration_date TIMESTAMPTZ NOT NULL
);
CREATE TABLE online_courses.feedback (
    FeedbackID SERIAL PRIMARY KEY,
    StudentID INT NOT NULL REFERENCES online_courses.student(StudentID),
    CreatorID INT NOT NULL REFERENCES online_courses.creator(CreatorID),
    CourseID INT NOT NULL REFERENCES online_courses.course(CourseID),
    Text VARCHAR(250) NOT NULL
);
CREATE TABLE online_courses.record (
    RecordID SERIAL PRIMARY KEY,
    StudentID INT NOT NULL REFERENCES online_courses.student(StudentID),
    CourseID INT NOT NULL REFERENCES online_courses.course(CourseID),
    Enrollment_date TIMESTAMPTZ NOT NULL,
    Payment_status VARCHAR(20) NOT NULL
        CONSTRAINT status_ok CHECK (
            Payment_status IN ('pending', 'paid', 'refunded', 'cancelled', 'failed')
        )
);
CREATE TABLE online_courses.task_check (
    TaskID INT REFERENCES online_courses.task_description(TaskID),
    StudentID INT REFERENCES online_courses.student(StudentID),
    Date TIMESTAMPTZ NOT NULL,
    Completion_file JSON NOT NULL,
    PRIMARY KEY (TaskID, StudentID)
);
CREATE TABLE online_courses.progress (
    ProgressID SERIAL PRIMARY KEY,
    StudentID INT REFERENCES online_courses.student(StudentID)
);
CREATE TABLE online_courses.certificate (
    CertificateID SERIAL PRIMARY KEY,
    ProgressID INT REFERENCES online_courses.progress(ProgressID),
    CourseID INT REFERENCES online_courses.course(CourseID),
    Date TIMESTAMPTZ NOT NULL,
    Certificate_scan JSON NOT NULL
);
CREATE TABLE online_courses.rate (
    RateID SERIAL PRIMARY KEY,
    TaskID INT,
    StudentID INT REFERENCES online_courses.student(StudentID),
    CreatorID INT REFERENCES online_courses.creator(CreatorID),
    ProgressID INT REFERENCES online_courses.progress(ProgressID),
    Score SMALLINT NOT NULL 
         CONSTRAINT score_ok CHECK (Score BETWEEN 0 AND 100),
    Comment VARCHAR(1000) NOT NULL,
    Rate_date TIMESTAMPTZ NOT NULL,
    FOREIGN KEY (TaskID, StudentID) REFERENCES online_courses.task_check(TaskID, StudentID)
);
