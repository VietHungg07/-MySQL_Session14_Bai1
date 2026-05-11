USE session14_bt;

DELIMITER //

CREATE PROCEDURE PayHospitalFee(IN p_patient_id INT, IN p_amount DECIMAL(18,2))
BEGIN
-- Bước 1: Trừ tiên trong ví
UPDATE Wallets SET balance = balance - p_amount WHERE patient_id = p_patient_id;

-- Giả lập sự cổ hệ thồng bất ngờ xảy ra tại đây (Cúp điện, rớt mạng ... )
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loi: Hệ thong gặp sự co mang đot ngot!';

-- Bước 2: Giảm trừ công nợ (Lệnh này không kịp chạy)
UPDATE Patient_Invoices SET total_due = total_due - p_amount WHERE patient_id = p_patient_id;
END //

DELIMITER ;
-- Lệnh call tái hiện lỗi
CALL PayHospitalFee(1, 200000);
-- Kiểm tra dữ liệu
SELECT * FROM Wallets WHERE patient_id = 1;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;
-- Lỗi là tiền đã bị trừ nhưng công nợ lại không giảm là ở đặc tính Atomicity phải được thực hiện toàn bộ hoặc không thực hiện gì cả.


-- Phần B: Sửa chữa mã nguồn
-- Xóa thủ tục cũ
DROP PROCEDURE IF EXISTS PayHospitalFee;
-- Viết lại procedure có Transaction
DELIMITER //

CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Giao dich that bai, da rollback!';
    END;

    START TRANSACTION;

    UPDATE Wallets
    SET balance = balance - p_amount
    WHERE patient_id = p_patient_id;

    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Loi: Khong thanh cong';

    UPDATE Patient_Invoices
    SET total_due = total_due - p_amount
    WHERE patient_id = p_patient_id;

    COMMIT;

END //
DELIMITER ;
-- Gọi
CALL PayHospitalFee(1, 200000);
-- Kiểm tra
SELECT * FROM Wallets WHERE patient_id = 1;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;