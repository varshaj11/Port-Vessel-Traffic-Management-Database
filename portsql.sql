create database Datadashboard;
use Datadashboard;
 
ALTER TABLE Vessels
ADD CONSTRAINT PK_vessels PRIMARY KEY (VESSEL_NO);
 
 
ALTER TABLE berths
ADD CONSTRAINT FK_berths_vessels
FOREIGN KEY (VESSEL_NO) REFERENCES vessels(VESSEL_NO);
 
 
ALTER TABLE PortCalls
ADD CONSTRAINT FK_portcalls_vessels
FOREIGN KEY (VESSEL_NO) REFERENCES vessels(VESSEL_NO);
 
 
--------berth utilization
SELECT portcalls.BERTHING_BERTH_CODE,
  COUNT(portcalls.VESSEL_NO) AS Total_Vessels_Berthed,
  MIN(portcalls.BERTHING_DATE) AS First_Berthing,
   MAX(portcalls.BERTHING_DATE) AS Last_Berthing
FROM portcalls
GROUP BY portcalls.BERTHING_BERTH_CODE
ORDER BY Total_Vessels_Berthed DESC;
 
-----------------average turnaround time of the vessels
SELECT portcalls.VESSEL_NAME,
AVG(DATEDIFF(HOUR, portcalls.BERTHING_DATE, portcalls.SAILED_DT)) AS Average_Turnaround_Hours
FROM portcalls
WHERE portcalls.SAILED_DT IS NOT NULL
GROUP BY portcalls.VESSEL_NAME
ORDER BY Average_Turnaround_Hours DESC;
 
------------active vessels
SELECT 
    portcalls.VESSEL_NO,
    portcalls.VESSEL_NAME,
    portcalls.BERTHING_DATE,
    portcalls.BERTHING_BERTH_CODE
FROM portcalls
WHERE portcalls.BERTHING_DATE IS NOT NULL
  AND portcalls.SAILED_DT IS NULL
ORDER BY portcalls.BERTHING_DATE;
 
------stored procedure to assign vessel to berth with availability check
 
CREATE PROCEDURE Assigning_Vessel_To_Berth
    @Vessel_No INT,
    @Berth_Code NVARCHAR(50),
    @Berthing_Date DATETIME
AS
BEGIN
    IF EXISTS (
        SELECT 1
FROM portcalls
  WHERE portcalls.BERTHING_BERTH_CODE = @Berth_Code
     AND portcalls.BERTHING_DATE = @Berthing_Date
    )
    BEGIN
        PRINT 'Berth is already occupied at the given time.';
  END
ELSE
  BEGIN
  INSERT INTO portcalls (VESSEL_NO, VESSEL_NAME, BERTHING_BERTH_CODE, BERTHING_DATE)
SELECT portcalls.VESSEL_NO, portcalls.VESSEL_NAME, @Berth_Code, @Berthing_Date
   FROM portcalls
  WHERE portcalls.VESSEL_NO = @Vessel_No;
PRINT 'Vessel successfully assigned to berth.';
    END
END;
 
----trigger to auto-update berth status when vessel departs
 
CREATE TRIGGER Update_Berth_Status
ON portcalls
AFTER UPDATE
AS
BEGIN
    IF UPDATE(SAILED_DT)
    BEGIN
UPDATE portcalls
  SET PRIORITY = 'AVAILABLE'
  WHERE portcalls.SAILED_DT IS NOT NULL;
  END
END;
 
 
--------to view vessel schedules
 
SELECT 
portcalls.VESSEL_NO,
  portcalls.VESSEL_NAME,
 portcalls.ANCHORAGE_DT,
  portcalls.BERTHING_DATE,
  portcalls.BERTHING_BERTH_CODE,
portcalls.SAILED_DT
FROM portcalls
ORDER BY portcalls.BERTHING_DATE;
 
------to view cargo volume
SELECT 
portcalls.BERTHING_BERTH_CODE,
  SUM(portcalls.CARGO_TONNAGE) AS Total_Cargo_Tonnage
FROM portcalls
GROUP BY portcalls.BERTHING_BERTH_CODE
ORDER BY Total_Cargo_Tonnage DESC;