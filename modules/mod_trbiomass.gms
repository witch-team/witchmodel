*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_trbiomass.gms
* Traditional Biomass Module
*
* This module handles traditional biomass energy usage in developing regions.
* Traditional biomass includes wood, charcoal, agricultural residues and dung
* used for cooking and heating in households.
*
* Key features:
* - Traditional biomass demand can be modeled in two ways:
*   1. Default: Endogenously driven by GDP per capita (higher income -> lower usage)
*   2. Exogenous: Fixed pathway specified by user ($setglobal trbiomass_exogenous)
* - Calibrated to historical data for developing regions like Sub-Saharan Africa,
*   South Asia, and parts of East Asia and Latin America
* - Usage ratio calculated based on income per capita relationship
*
* Note: Traditional biomass is an important but declining energy source in
* developing regions as households transition to modern cooking fuels.
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

*$setglobal trbiomass_exogenous

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

* Traditional biomass fuel and technology sets
set fuel 'Fuels' / 
    trbiomass 'Traditional biomass fuel'
/;
set s(fuel) / 
    trbiomass 'Traditional biomass fuel'
/;

* Traditional biomass technology sets
set j 'Technologies' /
    neltrbiomass 'Traditional biomass non-electric technology'
/;
set jreal(j) 'Real technologies' /
    neltrbiomass 'Traditional biomass non-electric technology'
/;
set jnel(jreal) 'Non-electric technologies' /
    neltrbiomass 'Traditional biomass non-electric technology'
/;
set jfed(jreal) 'Technologies with fuel input' /
    neltrbiomass 'Traditional biomass non-electric technology'
/;

* Technology mapping
set map_j(j,jj) 'Technology hierarchy mapping' /
    nelbio.neltrbiomass
/;

* Traditional biomass usage ratio based on income per capita
$macro trbio_ratio(t) \
min(1,trbio_ctr('beta',n)*log(mer2ppp(&t,n)*1e6*Q.l('y',&t,n)/l(&t,n))+trbio_ctr('alpha',n))

set conf /
$if set trbiomass_exogenous 'trbiomass_exogenous'.'enabled'
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_trbiomass'

parameter neltrbiomass0(t,n) 'Exogenous traditional biomass';
$loaddc neltrbiomass0

neltrbiomass0(tproj,n) = neltrbiomass0(tproj,n) * valuein(%last_year_calib%, div0(min(neltrbiomass0(tt,n), q_fen_valid('residential','solidbio',tt,n)), neltrbiomass0(tt,n)));
neltrbiomass0(tcalib,n) = min(neltrbiomass0(tcalib,n), q_fen_valid('residential','solidbio',tcalib,n));

parameter trbio_countries(n) 'countries where traditional biomass is still used';
$loaddc trbio_countries

$gdxin

parameter scale_trbiomass(n)  'scaling factor for traditional biomass';

parameter trbio_ctr(*,n);
trbio_ctr('alpha',n) = -0.7221;
trbio_ctr('beta',n)  =  0.1677;

parameter trbio_gdp_fun(t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

$ifthen.sc set static_calibration
q0('neltrbiomass',tcalib,n) = max(1e-6, neltrbiomass0(tcalib,n));
q0('neltrbiomass',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, q0('neltrbiomass',tt,n));
$endif.sc

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

MCOST_FUEL.fx('trbiomass',t,n) = 0;

$ifthen.trbgdp set trbiomass_exogenous
Q_IN.fx('trbiomass','neltrbiomass',t,n) = neltrbiomass0(t,n);
Q_FUEL.fx('trbiomass',t,n)              = neltrbiomass0(t,n);
Q_EN.fx('neltrbiomass',t,n)             = neltrbiomass0(t,n);
$endif.trbgdp

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

$ifthen.trbgdp not set trbiomass_exogenous

* Calculate initial share of traditional biomass in total primary energy supply
* phi represents the initial share normalized by the GDP ratio
trbio_ctr('phi',n)$trbio_countries(n) = valuein(%last_year_calib%, neltrbiomass0(tt,n) / (tpes(tt,n) * trbio_ratio(tt)));

* Calculate GDP-dependent function for traditional biomass share evolution over time
trbio_gdp_fun(t,n) = trbio_ctr('phi',n) * (1 - trbio_ratio(t));

* Calculate scaling factor to match historical data in base year
* Uses ratio of traditional biomass to remaining energy supply
scale_trbiomass(n)$trbio_countries(n) = valuein(%last_year_calib%, q0('neltrbiomass',tt,n) / (trbio_gdp_fun(tt,n) * tpes(tt,n)));

* Fix traditional biomass fuel values:
* For calibration years, use historical data
Q_FUEL.fx('trbiomass',t,n)$(not tfix(t) and tcalib(t)) = q0('neltrbiomass',t,n);

* For future years in relevant countries, calculate based on GDP-dependent share
* Uses scaling factor to maintain consistency with historical data
Q_FUEL.fx('trbiomass',t,n)$(not tfix(t) and tproj(t) and trbio_countries(n)) = 
    tpes(t,n) * scale_trbiomass(n) * trbio_gdp_fun(t,n);

* Cap trbiomass projections to first biomass class in GLOBIOM capacities
Q_FUEL.fx('trbiomass',t,n)$(Q_FUEL.l('trbiomass',t,n) gt Q_BIO_UP.l('wbp1',t,n)) = Q_BIO_UP.l('wbp1',t,n);

* Set input and energy values equal to fuel values for consistency
Q_IN.fx('trbiomass','neltrbiomass',t,n)$(not tfix(t))  = Q_FUEL.l('trbiomass',t,n);
Q_EN.fx('neltrbiomass',t,n)$(not tfix(t))              = Q_FUEL.l('trbiomass',t,n);

* Safeguard against negative values (can occur with incorrect startgdx values)
* Reset to exogenous historical values if negative values detected
loop((t,n)$(Q_FUEL.lo('trbiomass',t,n) < 0),
	Q_IN.fx('trbiomass','neltrbiomass',t,n)$(not tfix(t)) = neltrbiomass0(t,n);
	Q_FUEL.fx('trbiomass',t,n)$(not tfix(t))              = neltrbiomass0(t,n);
	Q_EN.fx('neltrbiomass',t,n)$(not tfix(t))             = neltrbiomass0(t,n);
);

$endif.trbgdp

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Parameters
trbio_ctr
trbio_gdp_fun
neltrbiomass0
scale_trbiomass

$endif
