*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/pol_emi_trading.gms
* Enable Emissions Trading Reporting
* --emi_trading=1
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Convergence tolerance for the emission permit market price [%]
$setglobal errtol_nip 0.01

* Convergence tolerance for the excess permits of CO2 [GtCe]
$setglobal errtol_co2 0.05

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set map_ierr_e(ierr, c_mkt);
map_ierr_e(ierr, c_mkt) = no;

$ifthen.et set emi_trading
set ierr 'Entries used for checking convergence' / 
nip
co2
/;

map_ierr_e('nip', 'nip') = yes;

$endif.et

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$ifthen.et set emi_trading

loop(c_mkt, errtol(ierr)$map_ierr_e(ierr, c_mkt) = %errtol_nip%);
errtol('co2') = %errtol_co2%;

* Relax tolerance for SSP5
$ifthen.x %baseline%=='ssp5'
loop(c_mkt, errtol(ierr)$map_ierr_e(ierr, c_mkt) = 0.02);
$endif.x

$endif.et

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* Ensure no trading in tfix
trading_t(c_mkt,t,n) = yes$(trading_t(c_mkt,t,n) and (not tfix(t)));

* By default no trading -> no cap, if t_cap was not set
if(card(t_cap) eq 0,
  t_cap(t,n) = yes$(sum(c_mkt$trading_t(c_mkt,t,n),1));
);

$endif
