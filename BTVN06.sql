USE RikkeiClinicDB;
-- B1: Nhận PatientID, ProductID, Quantity

-- B2: START TRANSACTION
-- bắt đầu transaction

-- B3: Lấy thông tin sản phẩm
-- gồm: StockQuantity, UnitPrice

-- B4: Kiểm tra tồn kho
-- nếu số lượng mua > tồn kho
-- rollback + báo lỗi

-- B5: Lấy thông tin ví
-- gồm: Balance, Status

-- B6: Kiểm tra trạng thái ví
-- nếu Inactive -> rollback

-- B7: Tính tổng tiền
-- TotalAmount = Quantity * UnitPrice

-- B8: Kiểm tra số dư ví
-- nếu không đủ -> rollback

-- B9: UPDATE Products
-- trừ tồn kho

-- B10: UPDATE Wallets
-- trừ tiền ví

-- B11: COMMIT
-- xác nhận giao dịch

-- B12: Trả thông báo thành công

-- Nếu lỗi xảy ra:
-- ROLLBACK toàn bộ transaction


-- Biến cục bộ cần khai báo
-- v_stock
-- v_price
-- v_total
-- v_balance
-- v_wallet_status


DELIMITER $$

CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_balance DECIMAL(10,2);
    DECLARE v_wallet_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Transaction rollback';
    END;

    START TRANSACTION;

    -- lấy thông tin sản phẩm
    SELECT StockQuantity, UnitPrice
    INTO v_stock, v_price
    FROM Products
    WHERE ProductID = p_product_id;

    -- kiểm tra tồn kho
    IF p_quantity > v_stock THEN
        ROLLBACK;
        SET p_message = 'That bai: Kho khong du san pham';
    ELSE

        -- lấy thông tin ví
        SELECT Balance, Status
        INTO v_balance, v_wallet_status
        FROM Wallets
        WHERE PatientID = p_patient_id;

        -- kiểm tra ví khóa
        IF v_wallet_status = 'Inactive' THEN
            ROLLBACK;
            SET p_message = 'That bai: Vi dang bi khoa';

        ELSE

            -- tính tổng tiền
            SET v_total = p_quantity * v_price;

            -- kiểm tra số dư
            IF v_total > v_balance THEN
                ROLLBACK;
                SET p_message = 'That bai: So du vi khong du';

            ELSE

                -- trừ tồn kho
                UPDATE Products
                SET StockQuantity = StockQuantity - p_quantity
                WHERE ProductID = p_product_id;

                -- trừ tiền ví
                UPDATE Wallets
                SET Balance = Balance - v_total
                WHERE PatientID = p_patient_id;

                COMMIT;

                SET p_message = 'Thanh cong: Da xu ly don hang';

            END IF;

        END IF;

    END IF;

END $$

DELIMITER ;

-- (1) Mua hàng hợp lệ
CALL ProcessEquipmentPurchase(
    1,
    1,
    2,
    @Message
);

SELECT @Message;

-- (2) Lỗi Out of stock
CALL ProcessEquipmentPurchase(
    1,
    1,
    999,
    @Message
);

SELECT @Message;
-- (3) Lỗi Insufficient funds
CALL ProcessEquipmentPurchase(
    2,
    3,
    10,
    @Message
);

SELECT @Message;
-- (4) Lỗi Locked Account
CALL ProcessEquipmentPurchase(
    3,
    1,
    1,
    @Message
);

SELECT @Message;