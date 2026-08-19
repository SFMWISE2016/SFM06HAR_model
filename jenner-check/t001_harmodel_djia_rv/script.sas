/* Adapted from HARmodel.sas (SFMWISE2016/SFM06HAR_model) for the Jenner compatibility bundle.
   Original script: libname proj1 'Z:\SFM'; + PROC IMPORT of DJIA_for_SAS.csv (Oxford-Man-style
   realized-volatility library, columns DateID / DJI2.rv / DJI2.rk / ...).
   Adaptation: the external PROC IMPORT + hardcoded Windows libname are replaced with an inline
   DATALINES step carrying the same two columns the script actually consumes (DateID, DJI2_rv),
   synthetic values in the same shape/range as realized-variance data. The macro loop range is
   scaled down from (22,275) to (22,85) to match the smaller synthetic sample while still
   exercising the weekly (5-day) and monthly (22-day) rolling-mean windows, the merge, the
   PROC REG regression, the CALL SYMPUT coefficient extraction, PROC EXPAND lead transform, and
   PROC SGPLOT. All other logic is unmodified from the original. */

data proj1_RV;
  infile datalines dsd;
  input DateID DJI2_rv;
  datalines;
20150601,0.000158366
20150602,0.000129866
20150603,0.000116368
20150604,0.000099761
20150605,0.000113949
20150608,0.000124551
20150609,0.000148082
20150610,0.000123298
20150611,0.000118613
20150612,0.000090401
20150615,0.000073519
20150616,0.000073841
20150617,0.000045433
20150618,0.000027363
20150619,0.000036356
20150622,0.000039053
20150623,0.000022279
20150624,0.000027635
20150625,0.000046201
20150626,0.000020000
20150629,0.000038349
20150630,0.000050238
20150701,0.000040653
20150702,0.000020000
20150703,0.000047433
20150706,0.000037628
20150707,0.000020000
20150708,0.000020000
20150709,0.000040850
20150710,0.000047073
20150713,0.000065501
20150714,0.000079285
20150715,0.000081459
20150716,0.000109845
20150717,0.000102558
20150720,0.000105680
20150721,0.000125444
20150722,0.000132555
20150723,0.000154258
20150724,0.000158899
20150727,0.000171173
20150728,0.000143923
20150729,0.000127597
20150730,0.000114960
20150731,0.000089747
20150803,0.000073715
20150804,0.000049775
20150805,0.000036453
20150806,0.000044594
20150807,0.000036484
20150810,0.000028695
20150811,0.000020000
20150812,0.000020000
20150813,0.000046199
20150814,0.000055081
20150817,0.000061629
20150818,0.000041898
20150819,0.000055645
20150820,0.000035449
20150821,0.000028217
20150824,0.000057588
20150825,0.000065988
20150826,0.000069405
20150827,0.000080482
20150828,0.000101053
20150831,0.000117613
20150901,0.000101356
20150902,0.000073282
20150903,0.000062209
20150904,0.000048274
20150907,0.000030933
20150908,0.000057507
20150909,0.000080089
20150910,0.000068970
20150911,0.000078296
20150914,0.000072034
20150915,0.000096907
20150916,0.000094438
20150917,0.000080331
20150918,0.000065128
20150921,0.000068811
20150922,0.000054575
20150923,0.000059650
20150924,0.000083520
20150925,0.000077484
20150928,0.000060643
20150929,0.000090495
20150930,0.000091067
20151001,0.000066521
20151002,0.000039348
20151005,0.000020000
20151006,0.000027647
20151007,0.000045172
20151008,0.000040501
20151009,0.000020000
;
run;

/*select DJIA data (full synthetic sample range)*/
data proj1_DJIA_rv;
set proj1_RV;
RV_daily= DJI2_rv;
if RV_daily=. then delete;
keep DateID RV_daily;
run;

/*create two labels for time and transform DateID into a date variable*/
data proj1_DJIA_rv;
set proj1_DJIA_rv;
t1=_n_;
t2=_n_;
DateID=input(put(DateID,z8.),yymmdd10.);
format DateID yymmdd10.;
keep t1 t2 DateID RV_daily;
run;

/*create leading 1 day daily realized volatility time sequence*/
data proj1_lead_RV_daily;
set proj1_DJIA_rv;
t2=t1+1;
lead_RV_daily=RV_daily;
keep t2 lead_RV_daily;
run;

/*calculate weekly and monthly realized volatility for each DateID*/
%macro cal_RV_weekly_and_monthly(a,b);
%do x= &a %to &b;
  data proj1_temp1;
  set proj1_DJIA_rv;
  where &x-4<=t2<=&x;
  run;

  proc means data=proj1_temp1 noprint mean;
  var RV_daily;
  output out=proj1_temp2;
  run;

  data proj1_temp3;
  set proj1_temp2;
  if _STAT_='MEAN' then RV_weekly=RV_daily;
  if RV_weekly=.  then delete;
  t2=&x;
  keep t2 RV_weekly;
  run;

  %if &x=&a %then %do;
    data proj1_RV_weekly;
	set proj1_temp3;
	run;
  %end;

  proc append base=proj1_RV_weekly data=proj1_temp3;

  data proj1_temp4;
  set proj1_DJIA_rv;
  where &x-21<=t2<=&x;
  run;

  proc means data=proj1_temp4 noprint mean;
  var RV_daily;
  output out=proj1_temp5;
  run;

  data proj1_temp6;
  set proj1_temp5;
  if _STAT_='MEAN' then RV_monthly=RV_daily;
  if RV_monthly=.  then delete;
  t2=&x;
  keep t2 RV_monthly;
  run;

  %if &x=&a %then %do;
    data proj1_RV_monthly;
	set proj1_temp6;
	run;
  %end;

  proc append base=proj1_RV_monthly data=proj1_temp6;
%end;

proc sort nodupkey data=proj1_RV_weekly;
by t2;
run;

proc sort nodupkey data=proj1_RV_monthly;
by t2;
run;

quit;
%mend;

%cal_RV_weekly_and_monthly(22,85);

/*prepare the data for running the HAR-RV model regression*/
data proj1_reg_rv;
merge proj1_DJIA_rv proj1_lead_RV_daily proj1_RV_weekly proj1_RV_monthly;
by t2;
if RV_monthly=.  then delete;
keep DateID t2 lead_RV_daily RV_daily RV_weekly RV_monthly;
run;

/*run the HAR-RV model regression*/
proc reg data=proj1_reg_rv noprint outest=proj1_betas;
model lead_RV_daily = RV_daily RV_weekly RV_monthly;
run;
quit;

/*get the coefficients of the HAR-RV model regression*/
data proj1_betas;
set proj1_betas;
call symput ("beta_daily",RV_daily);
call symput ("beta_weekly",RV_weekly);
call symput ("beta_monthly",RV_monthly);
call symput ("Int",Intercept);
run;

/*simulate the realized volatility by the HAR-RV model regression*/
data proj1_temp;
set proj1_reg_rv;
lead_RV_daily_est=&beta_daily.*RV_daily+&beta_weekly.*RV_weekly+&beta_monthly.*RV_monthly+&Int.;
keep DateID lead_RV_daily_est lead_RV_daily;
run;

/*prepare the data for plotting the observed RV and forecasted RV*/
proc expand data=proj1_temp out=proj1_plot method=none;
convert DateID = lead_DateID /transformout = (lead 1);
run;

data proj1_plot;
set proj1_plot;
Observed_RV=lead_RV_daily;
Forecasted_RV=lead_RV_daily_est;
keep lead_DateID Observed_RV Forecasted_RV;
run;

/*plot the observed RV and forecasted RV*/
proc sgplot data=proj1_plot;
title "Observed and forecasted RV based on HAR model: HARRV";
yaxis grid label ="Realized volatility";
xaxis grid label ="Time";
series x=lead_DateID y=Observed_RV;
series x=lead_DateID y=Forecasted_RV;
run;
