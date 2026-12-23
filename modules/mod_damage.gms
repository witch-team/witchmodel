*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_damage.gms
* Long-run Damages from Climate Change
* - Economic impacts
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

$setglobal dmgcost 'COACCH_NoSLR'
$setglobal dmgcostslr 'COACCH_SLR_Ad'

*$setglobal dmgcost 'COACCH_NoSLR'
*$setglobal dmgcostslr 'COACCH_SLR_NoAd'

*$setglobal dmgcost 'COACCH_All_impacts_NoAd'
*$setglobal dmgcostslr 'none'

$setglobal dmgcostpb 'p50'

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set conf /
'mod_damage'.'enabled'
$if set dmg_feedback 'dmg_feedback'.'enabled'
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_damage'

parameter comega(*,n,*);
$loaddc comega

*For non-convex functions
*comega('COACCH_NoSLR',n,'b2')$(comega('COACCH_NoSLR',n,'b2') le 0)=0;

parameter comega_slr(*,n,*);
$loaddc comega_slr

*for non-convex functions
*comega_slr('COACCH_SLR_Ad',n,'b2')$(comega_slr('COACCH_SLR_Ad',n,'b2') le 0)=0;
*comega_slr('COACCH_SLR_NoAd',n,'b2')$(comega_slr('COACCH_SLR_NoAd',n,'b2') le 0)=0;

*no positive impacts from SLR possible
comega_slr('COACCH_SLR_Ad',n,'b1')$(comega_slr('COACCH_SLR_Ad',n,'b1') le 0)=0;
comega_slr('COACCH_SLR_NoAd',n,'b1')$(comega_slr('COACCH_SLR_NoAd',n,'b1') le 0)=0;

parameter comega_qmul(*,n,*) 'Damage function quantile multiplier';
$loaddc comega_qmul

comega_qmul('%dmgcostslr%',n,'p05')$(comega_qmul('%dmgcostslr%',n,'p05') le 0) = 0;
comega_qmul('%dmgcost%',n,'p05')$(comega_qmul('%dmgcost%',n,'p05') le 0) = 0;

comega_qmul('%dmgcostslr%',n,'p05')$(comega_qmul('%dmgcostslr%',n,'p025') le 0) = 0;
comega_qmul('%dmgcost%',n,'p05')$(comega_qmul('%dmgcost%',n,'p025') le 0) = 0;

parameter temp_base(*) 'temperature adjustment for the damage function';
$loaddc temp_base

$gdxin

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

* Lower bound for temperature
TEMP.lo('atm',t,n)$tnofirst(t) = temp_base('%dmgcost%');

variable OMEGA(t,n) 'economic impact from climate change [% of GDP]';
loadvarbnd(OMEGA,'(t,n)',0,-inf,+inf);

* OMEGA fixed in first period
OMEGA.fx(t,n)$tfirst(t) = 1
*$if set dmg_feedback  + (comega_pos('%dmgcost%',n,'deg1')*0.859 + comega_pos('%dmgcost%',n,'deg2')*0.859**comega_pos('%dmgcost%',n,'deg3')+comega_pos('%dmgcost%',n,'deg4'))
*$if set dmg_feedback  + (comega_neg('%dmgcost%',n,'deg1')*0.859 + comega_neg('%dmgcost%',n,'deg2')*0.859**comega_neg('%dmgcost%',n,'deg3')+comega_neg('%dmgcost%',n,'deg4'))
;
*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqomega_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

**damage function
eqomega_%clt%(tp1,t,n)$(mapn_th1_last('%clt%'))..
                OMEGA(tp1,n) =e= 1 + comega_qmul('%dmgcost%',n,'%dmgcostpb%') *
                                     (comega('%dmgcost%',n,'b1') * (TEMP('atm',tp1,n) - temp_base('%dmgcost%')) + comega('%dmgcost%',n,'b2') * (TEMP('atm',tp1,n) - temp_base('%dmgcost%'))**2
                                   - comega('%dmgcost%',n,'b1') * (TEMP('atm','4',n) - temp_base('%dmgcost%')) - comega('%dmgcost%',n,'b2') * (TEMP('atm','4',n) - temp_base('%dmgcost%'))**2  
                                    + comega('%dmgcost%',n,'c')
                    + comega_qmul('%dmgcostslr%',n,'%dmgcostpb%') * (comega_slr('%dmgcostslr%',n,'b1') * GMSLR(tp1,n) + comega_slr('%dmgcostslr%',n,'b2') * GMSLR(tp1,n)**2)
                    - comega_qmul('%dmgcostslr%',n,'%dmgcostpb%') * (comega_slr('%dmgcostslr%',n,'b1') * GMSLR('4',n) - comega_slr('%dmgcostslr%',n,'b2') * GMSLR('4',n)**2)
                                     )
;

*-------------------------------------------------------------------------------
$elseif %phase%=='after_solve'

$ifthen.f not set solve_climate

* Adjust to lower bound when computing exogenously temperature
TEMP.fx('atm',t,n)$(not tfix(t) and TEMP.l('atm',t,n) le temp_base('%dmgcost%')) = temp_base('%dmgcost%');

$endif.f

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(OMEGA,'(t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='summary_report'

parameter resdam(t,n) 'Residual damage [T$]';
resdam(t, n) = Q.l('y', t, n) * (OMEGA.l(t, n) - 1);

parameter grossdam(t,n) 'Gross damage [T$]';
grossdam(t,n)$(year(t) gt 2020) = Q.l('y', t, n) * comega_qmul('%dmgcost%',n,'%dmgcostpb%') *
                                     (comega('%dmgcost%',n,'b1') * (TEMP.l('atm',t,n) - temp_base('%dmgcost%')) + comega('%dmgcost%',n,'b2') * (TEMP.l('atm',t,n) - temp_base('%dmgcost%'))**2 
                                   - comega('%dmgcost%',n,'b1') * (TEMP.l('atm','4',n) - temp_base('%dmgcost%')) - comega('%dmgcost%',n,'b2') * (TEMP.l('atm','4',n) - temp_base('%dmgcost%'))**2 
                                   + comega('%dmgcost%',n,'c'));

parameter dam_rep(t,n,*) 'Damages in terms of OMEGA approx [%GDP loss]';
dam_rep(t,n,'standard_gross')$(year(t) gt 2020) = comega_qmul('%dmgcost%',n,'%dmgcostpb%') *
                                     (comega('%dmgcost%',n,'b1') * (TEMP.l('atm',t,n) - temp_base('%dmgcost%')) + comega('%dmgcost%',n,'b2') * (TEMP.l('atm',t,n) - temp_base('%dmgcost%'))**2 
                                   - comega('%dmgcost%',n,'b1') * (TEMP.l('atm','4',n) - temp_base('%dmgcost%')) - comega('%dmgcost%',n,'b2') * (TEMP.l('atm','4',n) - temp_base('%dmgcost%'))**2 
                                   + comega('%dmgcost%',n,'c'))
;

$ifthen.slr set mod_slr
dam_rep(t,n,'SLR') = comega_qmul('%dmgcostslr%',n,'%dmgcostpb%') * (comega_slr('%dmgcostslr%',n,'b1') * GMSLR.l(t,n) + comega_slr('%dmgcostslr%',n,'b2') * GMSLR.l(t,n)**2) - (comega_qmul('%dmgcostslr%',n,'%dmgcostpb%') * (comega_slr('%dmgcostslr%',n,'b1') * GMSLR.l('4',n) - comega_slr('%dmgcostslr%',n,'b2') * GMSLR.l('4',n)**2));
$else.slr
dam_rep(t,n,'SLR') = 0;
$endif.slr

$elseif %phase%=='gdx_items'

* Parameters
comega


* Variables
OMEGA

* Report parameters
resdam
grossdam
dam_rep

$endif
