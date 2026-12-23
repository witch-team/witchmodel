*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_landuse.gms
* Landuse [simplified version of the land-use model]
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set fuel / biomass /;
set f(fuel) / biomass /;
set fuel_own_qfuel(fuel) / biomass /;

set e 'Emissions-related entities' /
    co2_afolu    # Emissions|CO2|AFOLU
    ch4_afolu    # Emissions|CH4|AFOLU
    n2o_afolu    # Emissions|N2O|AFOLU
    redd         # Avoided deforestation emissions from REDD+ programs
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    co2.co2_afolu
    ch4.ch4_afolu
    n2o.n2o_afolu
/;

set e_tax(e) 'Taxed emissions' /
    co2_afolu
    ch4_afolu
    n2o_afolu
/;

set e_tax_lu(e) 'Land-use emissions' /
    co2_afolu
    ch4_afolu
    n2o_afolu
/;

set cce(e) 'Emissions-related entities that cost' /
*redd
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter cluprice(t,n) 'Price of CO2 land-use emissions [T$/GtCeq]';
cluprice(t,n) = 0;

parameter cluprice_cap(t,n) 'Maximum price of CO2 landuse emissions[T$/GtCeq]';
cluprice_cap(t,n) = 200 / 1.10774 * 1e-3 * c2co2; # 200$/tCO2eq in 2010 USD

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

* lower bound to avoid infinite mcost
Q_FUEL.lo('biomass',t,n) = 1e-8;

* Land-use Emissions
Q_EMI.lo('co2_afolu',t,n) = -20;
Q_EMI.up('co2_afolu',t,n) = 20;

COST_EMI.lo('redd',t,n) = 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eq_bio_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Quantity of woody biomass. distributed as solid biomass for biomass plant, advanced biofuel and traditional biofuel.
eq_bio_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_FUEL('biomass',t,n) =e= Q_FUEL('solidbio',t,n) + Q_FUEL('trbiomass',t,n)
                            + Q_FUEL('advbiofuel',t,n) + Q_FUEL('trbiofuel',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

MCOST_FUEL.fx('biomass',t,n)$(not tfix(t)) = div0(COST_FUEL.l('biomass',t,n), Q_FUEL.l('biomass',t,n));
* Replace 0 values by the minimum cost of biomass
MCOST_FUEL.fx('biomass',t,n)$(MCOST_FUEL.l('biomass',t,n) eq 0)= smin(wbio_class, biomass_price(wbio_class,t));

* If emission markets are active, globiom_price is the price of CO2 emission permits
loop(c_mkt,
cluprice(t,n)$trading_t(c_mkt,t,n) = min(CPRICE.l(c_mkt,t), cluprice_cap(t,n));
);

* If there is a carbon tax on the energy sector, set the tax of CO2 land-use emissions
ctax(e_tax_lu,t,n)$(ctax('co2_ffi',t,n)) = min(ctax('co2_ffi',t,n), cluprice_cap(t,n));

* and globiom_price is the price of CO2 land-use emission tax
cluprice(t,n)$(ctax('co2_afolu',t,n)) = ctax('co2_afolu',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Parameters
cluprice
cluprice_cap

$endif
