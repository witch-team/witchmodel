*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_peat.gms
* Emissions from Peat Extraction
* - limited to Indonesia
* - works only with landuse_model=globiom
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set e 'Emissions-related entities' /
    co2peat      # CO2 from peat
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    co2_afolu.co2peat
/;

set cce(e) 'Emissions-related entities that cost' /
    co2peat
/;

set emi_peat_class 'co2 price class' /cbp1*cbp8/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_peat'

* PEAT emissions
parameter emi_peat_abat(emi_peat_class,n) 'Abatment of peat emissions [cum%] - OSIRIS';
$loaddc emi_peat_abat

* Prices
parameter emi_peat_price(emi_peat_class) 'CO2 price per class [T$/GtCeq] - GLOBIOM';
$loaddc emi_peat_price

$gdxin

$gdxin '%datapath%data_validation'
parameter q_emi_valid_peat;
$loaddc q_emi_valid_peat
$gdxin

parameter emi_co2_peat(t,n) 'Baseline peat emission [GtCe]';
emi_co2_peat(t,n) = q_emi_valid_peat('co2peat',t,n);
emi_co2_peat(t,n)$(year(t)>2100) = valuein(2100,emi_co2_peat(tt,n));

*--------------------------------------------------------------------------------
$elseif %phase%=='vars'

*PEAT abatment emissions
positive variable Q_PEAT(emi_peat_class,t,n) 'Peat abatment corresponding to avoided deforestation and afforestation emissions per class of carbon price';
loadvarbnd(Q_PEAT,'(emi_peat_class,t,n)',0,0,+inf);
Q_PEAT.up(emi_peat_class,t,n) = emi_peat_abat(emi_peat_class,n) * emi_co2_peat(t,n);

* Peat emissions
Q_EMI.lo('co2peat',t,n) = 0;
Q_EMI.up('co2peat',t,n) = emi_co2_peat(t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eq_emi_peat_%clt%
eq_emi_peat_abat_%clt%

$elseif %phase%=='eqs'

eq_emi_peat_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2peat',t,n) =e= emi_co2_peat(t,n) - sum(emi_peat_class, Q_PEAT(emi_peat_class,t,n));

eq_emi_peat_abat_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_EMI('co2peat',t,n) =e= sum(emi_peat_class, Q_PEAT(emi_peat_class,t,n) * emi_peat_price(emi_peat_class));

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(Q_PEAT,'(emi_peat_class,t,n)')

$elseif %phase%=='gdx_items'

* Parameters
emi_co2_peat
emi_peat_price
emi_peat_class

* Variables
Q_PEAT

$endif
