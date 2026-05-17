USE rikkeiclinicdb;

DROP TRIGGER IF EXISTS PreventDoubleBooking_Insert;
DROP TRIGGER IF EXISTS PreventDoubleBooking_Update;

DELIMITER //

CREATE TRIGGER PreventDoubleBooking_Insert
BEFORE INSERT ON Appointments
FOR EACH ROW
BEGIN
    DECLARE duplicate_count INT;

    -- Đếm xem bác sĩ đã có lịch nào trong khung giờ này chưa (Ngoại lệ 1: bỏ qua 'Cancelled')
    SELECT COUNT(*) INTO duplicate_count
    FROM Appointments
    WHERE doctor_id = NEW.doctor_id
      AND appointment_date = NEW.appointment_date
      AND status <> 'Cancelled';

    -- Nếu tìm thấy lịch trùng, chặn giao dịch
    IF duplicate_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    END IF;
END //

CREATE TRIGGER PreventDoubleBooking_Update
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN
    DECLARE duplicate_count INT;

    -- Chỉ kiểm tra trùng lịch nếu có sự thay đổi bác sĩ hoặc thay đổi ngày giờ khám
    IF NEW.doctor_id <> OLD.doctor_id OR NEW.appointment_date <> OLD.appointment_date THEN
        
        -- Đếm lịch trùng. Bỏ qua cancelled và id hiện tại đang check
        SELECT COUNT(*) INTO duplicate_count
        FROM Appointments
        WHERE doctor_id = NEW.doctor_id
          AND appointment_date = NEW.appointment_date
          AND status <> 'Cancelled'
          AND appointment_id <> OLD.appointment_id;

        -- Nếu tìm thấy lịch trùng, chặn giao dịch
        IF duplicate_count > 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
        END IF;
        
    END IF;
END //

DELIMITER ;

INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
VALUES (201, 3, 101, '2026-08-15 14:00:00', 'Pending');

INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
VALUES (202, 3, 101, '2026-06-10 08:30:00', 'Pending');

INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
VALUES (203, 1, 101, '2026-05-02 10:00:00', 'Pending');

UPDATE Appointments 
SET status = 'Completed' 
WHERE appointment_id = 104;