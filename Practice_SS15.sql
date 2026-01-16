/*
 * DATABASE SETUP - SESSION 15 EXAM
 * Database: StudentManagement
 */

DROP DATABASE IF EXISTS StudentManagement;
CREATE DATABASE StudentManagement;
USE StudentManagement;

-- =============================================
-- 1. TABLE STRUCTURE
-- =============================================

-- Table: Students
CREATE TABLE Students (
    StudentID CHAR(5) PRIMARY KEY,
    FullName VARCHAR(50) NOT NULL,
    TotalDebt DECIMAL(10,2) DEFAULT 0
);

-- Table: Subjects
CREATE TABLE Subjects (
    SubjectID CHAR(5) PRIMARY KEY,
    SubjectName VARCHAR(50) NOT NULL,
    Credits INT CHECK (Credits > 0)
);

-- Table: Grades
CREATE TABLE Grades (
    StudentID CHAR(5),
    SubjectID CHAR(5),
    Score DECIMAL(4,2) CHECK (Score BETWEEN 0 AND 10),
    PRIMARY KEY (StudentID, SubjectID),
    CONSTRAINT FK_Grades_Students FOREIGN KEY (StudentID) REFERENCES Students(StudentID),
    CONSTRAINT FK_Grades_Subjects FOREIGN KEY (SubjectID) REFERENCES Subjects(SubjectID)
);

-- Table: GradeLog
CREATE TABLE GradeLog (
    LogID INT PRIMARY KEY AUTO_INCREMENT,
    StudentID CHAR(5),
    OldScore DECIMAL(4,2),
    NewScore DECIMAL(4,2),
    ChangeDate DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- 2. SEED DATA
-- =============================================

-- Insert Students
INSERT INTO Students (StudentID, FullName, TotalDebt) VALUES 
('SV01', 'Ho Khanh Linh', 5000000),
('SV03', 'Tran Thi Khanh Huyen', 0);

-- Insert Subjects
INSERT INTO Subjects (SubjectID, SubjectName, Credits) VALUES 
('SB01', 'Co so du lieu', 3),
('SB02', 'Lap trinh Java', 4),
('SB03', 'Lap trinh C', 3);

-- Insert Grades
INSERT INTO Grades (StudentID, SubjectID, Score) VALUES 
('SV01', 'SB01', 8.5), -- Passed
('SV03', 'SB02', 3.0); -- Failed


-- Phan A - Co ban
-- Cau 1
delimiter //
drop trigger if exists Cau1//
create trigger Cau1
before insert on grades
for each row
begin
  if new.score < 0 then
    set new.score = 0;
  elseif new.score > 10 then
    set new.score = 10;
  end if;
end//
delimiter ;

-- Cau 2
start transaction;

insert into students(studentid, fullname, totaldebt)
values ('SV02', 'Ha Bich Ngoc', 0);

update students
set totaldebt = 5000000
where studentid = 'sv02';

commit;

-- Phan B - Kha
-- Cau 3
delimiter //
drop trigger if exists Cau3//
create trigger Cau3
after update on grades
for each row
begin
  if not (old.score <=> new.score) then
    insert into gradelog(studentid, oldscore, newscore, changedate)
    values (new.studentid, old.score, new.score, now());
  end if;
end//
delimiter ;

-- Cau 4
delimiter //
drop procedure if exists Cau4//
create procedure Cau4()
begin
  declare debt decimal(10,2);
  declare exit handler for sqlexception
  begin
    rollback;
  end;

  start transaction;
  select totaldebt into debt
  from students
  where studentid = 'sv01'
  for update;

  if debt is null then
    rollback;
  else
    update students
    set totaldebt = totaldebt - 2000000
    where studentid = 'sv01';
    select totaldebt into debt
    from students
    where studentid = 'sv01';
    if debt < 0 then
      rollback;
    else
      commit;
    end if;
  end if;
end//
delimiter ;

-- Phan C - Gioi
-- Cau 5
delimiter //
drop trigger if exists Cau5//
create trigger Cau5
before update on grades
for each row
begin
  if old.score >= 4.0 then
    signal sqlstate '45000'
      set message_text = 'khong duoc sua diem khi da qua mon';
  end if;
end//
delimiter ;

-- Cau 6
delimiter //
drop procedure if exists Cau6//
create procedure Cau6(
  in p_studentid char(5),
  in p_subjectid char(5)
)
begin
  declare score_old decimal(4,2);

  declare exit handler for sqlexception
  begin
    rollback;
  end;

  start transaction;

  select score into score_old
  from grades
  where studentid = p_studentid and subjectid = p_subjectid
  for update;

  if row_count() = 0 then
    rollback;
  else
    insert into gradelog(studentid, oldscore, newscore, changedate)
    values (p_studentid, score_old, null, now());

    delete from grades
    where studentid = p_studentid and subjectid = p_subjectid;

    if row_count() = 0 then
      rollback;
    else
      commit;
    end if;
  end if;
end//
delimiter ;

select * from students;
select * from grades;
select * from gradelog order by logid desc;
