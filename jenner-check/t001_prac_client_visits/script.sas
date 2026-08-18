/* Adapted from main_code.sas.
   The original PROC IMPORT steps read two CSVs from a hardcoded Windows
   OneDrive path (prac_detail.csv, client_detail.csv). Those are replaced
   below with inline DATA steps carrying synthetic sample rows in the same
   column layout (prac_id/prac_chsa/prac_status/startdate and
   Clnt_id/Clnt_chsa/Clmnum/Prac_id/servdt) so the bundle is self-contained.
   The join, filter, and reporting logic below is otherwise unchanged from
   the author's script. */

data df_prac;
	length prac_id 8 prac_chsa 8 prac_status $1 startdate 8;
	format startdate date9.;
	input prac_id prac_chsa prac_status $ startdate :date9.;
	datalines;
6001 8525 A 01OCT2020
6002 8526 A 01AUG2019
6003 8526 I 01JUL2019
6004 9643 A 01OCT2020
6005 8525 A 01NOV2020
6006 5454 I 01NOV2020
6007 8525 A 15SEP2020
;
run;

data df_client;
	length Clnt_id $1 Clnt_chsa 8 Clmnum 8 Prac_id 8 servdt 8;
	format servdt date9.;
	input Clnt_id $ Clnt_chsa Clmnum Prac_id servdt :date9.;
	datalines;
A 5454 200101 6006 30SEP2020
B 8525 200102 6001 05DEC2020
C 8525 200103 6001 20AUG2020
D 3497 200104 6007 07NOV2020
E 8525 200105 6005 04OCT2020
F 8525 200106 6005 16NOV2020
G 5454 200107 6004 18NOV2020
H 8525 200108 6005 24DEC2020
;
run;

PROC SQL;
	/*Prepare table*/
	CREATE TABLE finalanswer AS
	SELECT
		x.startdate FORMAT = date9.
		,y.servdt FORMAT = date9. AS ServeDate /*Rename column names*/
		,x.prac_id AS Practitioner
		,x.prac_status AS Status
		,y.Clnt_id AS Client_id
		,y.Clmnum AS Client_number
	FROM
		df_prac AS x
		,df_client AS y
	WHERE
		/*Match and merge the two tables*/
		(y.prac_id = x.prac_id)
	AND
	/*Filter according to requisite conditions, active status, date after Sept 2020, prac_chsa*/
		((x.prac_status = 'A' & x.startdate >= '01OCT2020'd & x.prac_chsa = 8525) OR
		 (x.prac_status = 'A' & x.startdate >= '01OCT2020'd & x.prac_chsa = 8526))
	AND
		((y.servdt >= '01OCT2020'd & y.Clnt_chsa = 8525) OR
		 (y.servdt >= '01OCT2020'd & y.Clnt_chsa = 8526))
	;
QUIT;

PROC PRINT data=WORK.finalanswer;
VAR ServeDate Practitioner Status Client_id Client_number;
	TITLE "List of Unique Patients Visiting Active Practitioners After Sep 2020";
	FOOTNOTE "*A is Active, I is Inactive";
RUN;

*A is Active, I is Inactive;

FOOTNOTE;
PROC SQL;
	TITLE "Grouped by Practitioner";
	SELECT Practitioner, count(Practitioner) as Frequency
	FROM finalanswer
	GROUP BY Practitioner;
QUIT;
