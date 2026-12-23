*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_mac_harmsen.gms
* EPA MAC implementation on non-CO2 GHG
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'


$elseif %phase%=='sets'

set cmacc 'MAC curves coefficients' /c0*c4/;

set emac(e) 'Emissions with mac curves' /
ch4_coal
ch4_oil
ch4_gas
ch4_ldf
ch4_sew
n2o_wst # n2o sewage
n2o_aap # adipic acid production
n2o_nap # nitric acid production
n2o_tra # transportation
/;


set cce(e) 'Emissions-related entities that have abatment cost' /
ch4_coal
ch4_oil
ch4_gas
ch4_ldf
ch4_sew
n2o_wst
n2o_aap
n2o_nap
n2o_tra
/;

set eharm(emac) 'Emissions-related entities with Harmsen macc curves' /
ch4_coal
ch4_oil
ch4_gas
ch4_ldf
ch4_sew
n2o_wst
n2o_aap
n2o_nap
n2o_tra
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter cn(cmacc) "Numeric exponents of coefficients" /c0 0, c1 1, c2 2, c3 3, c4 4/;
parameter max_abate(eharm,t,n) "Maximum emissions abated for Harmsen dataset  [GtCeq/yr]";
parameter base(eharm,t,n) "SSP2 baseline emissions for Harmsen dataset [GtCeq/yr]";
parameter coeff(eharm,cmacc,t,n) "Coefficients for Harmsen MAC curves";
parameter mac_inertia(eharm,t) "maximum rate of change of abatement fraction per year";

$gdxin '%datapath%data_mod_mac_harmsen'
parameter coef_coal(cmacc,t,n), coef_oil(cmacc,t,n), coef_gas(cmacc,t,n);
$loaddc coef_coal coef_oil coef_gas coeff=coef_nonff max_abate base
$gdxin

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

* from Harmsen et al.
mac_inertia("ch4_coal",t) = 0.027;
mac_inertia("ch4_oil",t) = 0.053;
mac_inertia("ch4_gas",t) = 0.031;
mac_inertia("ch4_ldf",t) = 0.038;
mac_inertia("ch4_sew",t) = 0.031;
mac_inertia("n2o_wst",t) = 0.025;
mac_inertia("n2o_aap",t) = 0.1;
mac_inertia("n2o_nap",t) = 0.09;
mac_inertia("n2o_tra",t) = 0.043;

$if set no_mac_inertia_oghg mac_inertia(eharm,t) = 1;

coeff("ch4_coal",cmacc,t,n) = coef_coal(cmacc,t,n);
coeff("ch4_oil",cmacc,t,n) = coef_oil(cmacc,t,n);
coeff("ch4_gas",cmacc,t,n) = coef_gas(cmacc,t,n);

max_abate(eharm,t,n)$(base(eharm,t,n) > 0 and max_abate(eharm,t,n) > 0) = max_abate(eharm,t,n)/base(eharm,t,n); # back to fraction of baseline
max_abate(eharm,t,n)$(base(eharm,t,n) <= 0 or max_abate(eharm,t,n) <= 0) = 0; # no abatement if no baseline

ghg_baseline(eharm,t,n)$(year(t) <= 2020) = q_emi_valid_ghg(eharm,t,n);
ghg_baseline(eharm,t,n)$(base(eharm,t,n) > 0 and year(t) > 2020) = base(eharm,t,n) / valuein(2020,base(eharm,tt,n)) * valuein(2020,q_emi_valid_ghg(eharm,tt,n)) ; # scale baseline to ceds and jeep trend from SSP2 IMAGE (from Harmsen)
ghg_baseline(eharm,t,n)$(base(eharm,t,n) <= 0  and year(t) > 2020) = valuein(2020,q_emi_valid_ghg(eharm,tt,n)) ; # constant baseline emissions if no baseline according to Harmsen

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable ABAT_FRAC(eharm,t,n) 'Fraction of abated emissions';
loadvarbnd(ABAT_FRAC,'(eharm,t,n)',0,0,1);

COST_EMI.lo(eharm(emac),t,n)$cce(emac) = 1e-12; # Should be very low!
ABAT_FRAC.up(eharm,t,n) = max_abate(eharm,t,n);

ABAT_FRAC.fx(eharm,t,n)$(year(t) le 2020) = 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_emi_eharm_%clt%
eqcost_emi_eharm_%clt%
eqmcost_emi_eharm_%clt%
eqq_inertia_eharm_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

eqq_emi_eharm_%clt%(eharm,t,n)$(mapn_th('%clt%') and year(t) > 2020)..
      Q_EMI_ABAT(eharm,t,n) =e= BAU_Q_EMI(eharm,t,n) * ABAT_FRAC(eharm,t,n);

eqq_inertia_eharm_%clt%(eharm,t,tp1,n)$(mapn_th1('%clt%') and year(tp1) > 2020)..
ABAT_FRAC(eharm,tp1,n) =l= ABAT_FRAC(eharm,t,n) + tlen(t) * mac_inertia(eharm,t);

eqcost_emi_eharm_%clt%(eharm,t,n)$(mapn_th('%clt%') and cce(eharm) and year(t) > 2020)..
      COST_EMI(eharm,t,n) =g= 1e-3 * BAU_Q_EMI(eharm,t,n) * sum(cmacc, coeff(eharm,cmacc,t,n) * power(ABAT_FRAC(eharm,t,n), cn(cmacc)+1 ) / (cn(cmacc)+1) );

eqmcost_emi_eharm_%clt%(eharm,t,n)$(mapn_th('%clt%') and cce(eharm) and year(t) > 2020)..
      MCOST_EMI(eharm,t,n) =e= sum(cmacc, coeff(eharm,cmacc,t,n) * power(ABAT_FRAC(eharm,t,n), cn(cmacc) ) );

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(Q_EMI_ABAT,'(e,t,n)')
tfixvar(ABAT_FRAC,'(eharm,t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
eharm

* Parameters
coeff
max_abate
base

* Variables
Q_EMI_ABAT
ABAT_FRAC
MCOST_EMI

$endif
