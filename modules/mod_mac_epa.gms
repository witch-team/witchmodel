*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_mac_epa.gms
* EPA MAC implementation on non-CO2 GHG
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'


$elseif %phase%=='sets'

set epa_macn 'MAC curves name' /
mac_aerosol
mac_aluminium
*mac_coalmining # from Harmsen
*mac_cropland # Already implemented in GLOBIOM
mac_elpwrsystem
mac_fireprotect
mac_flatpanel
mac_foams
mac_hcfc22
*mac_landfill # from Harmsen
*mac_livestock # Already implemented in GLOBIOM
mac_magnesium
*mac_nacid # from Harmsen
*mac_oilgassys # from Harmsen
mac_pvcell
mac_refaircond
*mac_ricecult # Already implemented in GLOBIOM
mac_semicond
mac_solvent
*mac_wastewater # from Harmsen
/;

set macc 'MAC curves classes' /mc0*mc7/;

set emac(e) 'Emissions with mac curves' /
*n2o_ffi
*ch4_wst
*n2o_wst
c2f6 
c6f14 
cf4 
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23 
hfc245fa
hfc32 
hfc43-10
sf6
/;


set cce(e) 'Emissions-related entities that have abatment cost' /
*ch4_ffi
*n2o_ffi
*ch4_wst
*n2o_wst
c2f6 
c6f14 
cf4 
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23 
hfc245fa
hfc32 
hfc43-10 
sf6
/;


set eepa(emac) 'Emissions with EPA mac curves' /
*n2o_ffi
*ch4_wst
*n2o_wst
c2f6 
c6f14 
cf4 
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23 
hfc245fa
hfc32 
hfc43-10
sf6
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_mac_epa'

parameter mac(*,*,*,t,n) 'MAC curves min, max reduction per class [GtCe]';
parameter mac_price(*,*,t,n) 'MAC curves price [2005$/GtCe]';
parameter mac_base_emi(*,t,n) 'Baseline emission for the specific MAC curve [GtCe]';
parameter mace(*,e) 'Share of emission reduction in emission';
$loaddc mac mac_price mac_base_emi mace

parameter mac_proj(eepa,t,n);
mac_proj(eepa,t,n) = 1; 

$gdxin

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable ABAT_CLASS(epa_macn,macc,eepa,t,n) 'GHG emission abatement [GtCe]';
loadvarbnd(ABAT_CLASS,'(epa_macn,macc,eepa,t,n)',0,0,100);

* Setup MAC curves
ABAT_CLASS.lo(epa_macn,macc,eepa,t,n) = 0;
ABAT_CLASS.up(epa_macn,macc,eepa,t,n) = 0;
ABAT_CLASS.up(epa_macn,'mc0',eepa,t,n)$(mac('min','mc1',epa_macn,t,n)>0) = mac('min','mc1',epa_macn,t,n) * mace(epa_macn,eepa) ;
ABAT_CLASS.up(epa_macn,macc,eepa,t,n)$(mac('max',macc,epa_macn,t,n)>0) = (mac('max',macc,epa_macn,t,n) - mac('min',macc,epa_macn,t,n)) * mace(epa_macn,eepa);

COST_EMI.lo(eepa(emac),t,n)$cce(emac) = 1e-12; # Should be very low!

* Price for the first class
mac_price('mc0',epa_macn,t,n) = mac_price('mc1',epa_macn,t,n) / 2; 

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_emi_emac_%clt%
eqq_emi_emac_hfc_%clt%
eqcost_emi_emac_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

eqq_emi_emac_%clt%(eepa,t,n)$(mapn_th('%clt%') and (year(t)>2015))..
      Q_EMI_ABAT(eepa,t,n) =e= mac_proj(eepa,t,n) * sum((epa_macn,macc), ABAT_CLASS(epa_macn,macc,eepa,t,n));

eqq_emi_emac_hfc_%clt%(epa_macn,macc,t,n)$(mapn_th('%clt%') and (year(t)>2015) and (sum(eepa$map_e('hfc',eepa),mace(epa_macn,eepa))>0))..
      sum(eepa$map_e('hfc',eepa),ABAT_CLASS(epa_macn,macc,eepa,t,n)) =l= smax(eepa,ABAT_CLASS.up(epa_macn,macc,eepa,t,n));

eqcost_emi_emac_%clt%(eepa,t,n)$(mapn_th('%clt%') and cce(eepa) and (year(t)>2015))..
      COST_EMI(eepa,t,n) =g= sum((epa_macn,macc), ABAT_CLASS(epa_macn,macc,eepa,t,n) * mac_price(macc,epa_macn,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* keep always the highest scale factor or MAC
mac_proj(eepa,t,n) = 1;
mac_proj(eepa,t,n)$(valuein(2030, BAU_Q_EMI.l(eepa,tt,n)) > 0 and year(t)>2030) =
                    BAU_Q_EMI.l(eepa,t,n)/valuein(2030, BAU_Q_EMI.l(eepa,tt,n));
loop((t,tm1)$(pre(tm1,t) and year(t)>2030),
  mac_proj(eepa,t,n)$(mac_proj(eepa,t,n)<mac_proj(eepa,tm1,n))=mac_proj(eepa,tm1,n);
);

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(Q_EMI_ABAT,'(e,t,n)')
tfixvar(ABAT_CLASS,'(epa_macn,macc,eepa,t,n)')

$elseif %phase%=='gdx_items'

emac
eepa
macc

mac
mac_price
mac_proj
mac_base_emi
mace

* Variables
Q_EMI_ABAT
ABAT_CLASS

$endif
