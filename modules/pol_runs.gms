*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/pol_runs.gms
* Sequence of Nash-loop runs
*
* Options:
*  [ --nnr=1 ]
*        Number of normal nash-loop run
*  [ --nbb=3 ]
*        Number of banking & borrowing nash-loop run
*  [ --ntr=1 ]
*        Number of trade nash-loop run
*  [ --ntx=1 ]
*        Number of tax nash-loop run
*  [--no_speculation=1]
*        No specualtion on emission permi when banking and borrowing
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Number of normal nash-loop run
$setglobal NNR 1
* Number of banking & borrowing nash-loop run
$setglobal NBB 3
* Number of trade nash-loop run
$setglobal NTR 1
* Number of tax nash-loop run
$setglobal NTX 1

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

* Runs
set run /r1*r%NNR%, bb1*bb%NBB%, trade1*trade%NTR%,  tax1*tax%NTX%/;
set normal_run(run) /r1*r%NNR%/;
set bb_run(run) /bb1*bb%NBB%/;
set trade2tax_run(run) /trade1*trade%NTR%/;
set tax_run(run) /tax1*tax%NTX%/;
set to_run(run);

set t_cap(t,n) 'Cap on emissions time periods and regions';
t_cap(t,n) = no;

set tbab(t,n) 'Banking and borrowing time periods and regions';
tbab(t,n) = no;

set e 'Emissions-related entities' /
    sav    # saved permits
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter emi_cap0(t,n) 'Emissions cap in first run';
parameter saving_bb1(t,n) 'Savings in the first run';
saving_bb1(t,n) = 0;

parameter corr_factor(t) 'Correction factor for trade2tax runs';
corr_factor(t) = 1;

*-------------------------------------------------------------------------------
$elseif %phase%=='policy'

emi_cap0(t,n) = emi_cap(t,n);

e_cap('sav') = yes;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable CUM_SAV(t,n) 'Cumulative saving emissions [GtCe]';
loadvarbnd(CUM_SAV,'(t,n)',0,-inf,+inf);
CUM_SAV.fx(tfirst,n) = 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='before_nashloop'

tbab(t,n)=no;

if(bb_run(run),
  tbab(t,n)=yes$(sum((c_mkt)$trading_t(c_mkt,t,n),1) and (year(t) le 2100));
  if(bb_run(run) and bb_run(run-1),
    saving_bb1(t,n) = saving_bb1(t,n) + Q_EMI.l('sav',t,n);
    emi_cap(t,n)$(not tfix(t)) = (emi_cap(t,n)  - Q_EMI.l('sav',t,n));
  );
);

if(trade2tax_run(run) and trade2tax_run(run-1),
  corr_factor(t)$(sum((c_mkt,n)$trading_t(c_mkt,t,n),1) and (year(t) le 2100)) = sum(n, emi_cap(t,n) + sum(c_mkt$trading_t(c_mkt,t,n),Q_EMI.l(c_mkt,t,n)))/sum(n, emi_cap(t,n));
  emi_cap(t,n)$(sum((c_mkt)$trading_t(c_mkt,t,n),1)) = (emi_cap(t,n) + sum(c_mkt$trading_t(c_mkt,t,n),Q_EMI.l(c_mkt,t,n)) - Q_EMI.l('sav',t,n));
  emi_cap(t,n)$(sum((c_mkt)$trading_t(c_mkt,t,n),1) and (year(t) le 2100)) = emi_cap(t,n)/corr_factor(t);
);

if(tax_run(run),
  trading_t(c_mkt,t,n) = no;
  t_cap(t,n) = no;
);

internal_clt(c_mkt,clt)$(internal(c_mkt) and (sum((t,n)$(map_clt_n(clt,n) and trading_t(c_mkt,t,n)),1) ge 1)) = yes;
trading_t(c_mkt,t,n) = yes$(trading_t(c_mkt,t,n) and (not tfix(t)));

* By default no trading -> no cap, if t_cap was not set
if(card(t_cap) eq 0,
  t_cap(t,n) = yes$(sum(c_mkt$trading_t(c_mkt,t,n),1));
);

* Check the consistency between tbab and trading_t
loop((t,n),
  abort$(tbab(t,n) and (sum(c_mkt,1$trading_t(c_mkt,t,n)) eq 0)) 'Banking and borrowing time period is not consistent with the carbon permit market';
);

* Check parameters for tax_runs
if(tax_run(run),
  abort$(sum((t,c_mkt), CPRICE.l(c_mkt,t)) gt 0) 'tax_run with CPRICE nip not zero';
  abort$(sum((t,n,ghg), ctax(ghg,t,n)) eq 0) 'tax_run w/o ctax specified';
);

* by default banking and borrowing is allowed. 
* To allow only banking -> Q_EMI.lo('sav',t,n)$tbab(t,n) = 0;
Q_EMI.up('sav',t,n)$((not tfix(t)) and (tbab(t,n))) = 10;
Q_EMI.lo('sav',t,n)$((not tfix(t)) and (tbab(t,n))) = -10;
Q_EMI.fx('sav',t,n)$((not tfix(t)) and (not tbab(t,n))) = 0;

CUM_SAV.up(t,n)$((not tfix(t)) and (tbab(t,n))) = 20;
CUM_SAV.lo(t,n)$((not tfix(t)) and (tbab(t,n))) = -20;
loop((t,tm1)$pre(tm1,t),
  CUM_SAV.fx(t,n)$((not tfix(t)) and (tfirst(t) or (not tbab(tm1,n)) or (not tbab(t,n))))=0;
);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqcum_sav_%clt%
$if set no_speculation eqq_emi_sav_nospec_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Banking and Borrowing mechanism
eqcum_sav_%clt%(t,tp1,n)$(mapn_th1('%clt%') and tbab(t,n))..
    CUM_SAV(tp1,n) =e= CUM_SAV(t,n) + tlen(t) * Q_EMI('sav',t,n);

* Prohibits speculation of permits
$ifthen.x set no_speculation
eqq_emi_sav_nospec_%clt%(t,n)$(mapn_th('%clt%') and tbab(t,n))..
    Q_EMI('sav',t,n) =l= 1e6 * sum(c_mkt$trading_t(c_mkt,t,n), (abs(Q_EMI(c_mkt,t,n)) - Q_EMI(c_mkt,t,n)));
$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='after_nashloop'

* Last bb_run
if(bb_run(run) and (not bb_run(run+1)),
    Q_EMI.l('sav',t,n)$(not tfix(t)) = Q_EMI.l('sav',t,n)+saving_bb1(t,n);
    emi_cap(t,n)$(not tfix(t)) = emi_cap0(t,n);
);

* Last trade2tax
if(trade2tax_run(run) and (not trade2tax_run(run+1)),
    Q_EMI.l(c_mkt,t,n)$(not tfix(t)) = Q_EMI.l(c_mkt,t,n)+saving_bb1(t,n);
    emi_cap(t,n)$(not tfix(t)) = emi_cap0(t,n);
    ctax(ghg,t,n)$(not tfix(t)) = sum(c_mkt$trading_t(c_mkt,t,n), CPRICE.l(c_mkt,t));
    CPRICE.l(c_mkt,t)$(not tfix(t)) = 0;
);

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(CUM_SAV,'(t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

CUM_SAV

normal_run
bb_run
trade2tax_run
tax_run

tbab

$endif
