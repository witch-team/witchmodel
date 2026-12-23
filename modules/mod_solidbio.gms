*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_solidbio.gms
* Bioenergy power plant
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'
set fuel / solidbio 'solid biomass' /;
set s(fuel) / solidbio /;
set j /nelsolidbio  'End-use | Solid Biomass'/;
set jreal /nelsolidbio/;
set jnel /nelsolidbio/;
set jfed(jreal) /nelsolidbio/;
set jnel_ren(jreal) 'Renewable power generation technologies' /nelsolidbio/;
set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
    nelbio.nelsolidbio
/;
*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'
csi0('solidbio','nelsolidbio',t,n) = 1;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'
csi('solidbio','nelsolidbio',t,n) = 1;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'
# hypothesis of no transformation price from biomass to solid biomass
MCOST_FUEL.fx('solidbio',t,n) = 0;

Q_FUEL.fx('solidbio',tcalib,n)$(not trbio_countries(n)) = max(q_fuel_valid_weo('solidbio',tcalib,n), 1e-2);

Q_FUEL.fx('solidbio',tcalib,n)$trbio_countries(n) = max(1e-2,
    # non-residential use
    q_fuel_valid_weo('solidbio',tcalib,n)
    # remove trbiomass 
    - min(neltrbiomass0(tcalib,n), q_fen_valid('residential','solidbio',tcalib,n))    
);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_en_lb_elpb_new_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* We use at least 80% of elpb_new capacities
eqq_en_lb_elpb_new_%clt%(t,n)$(mapn_th('%clt%') and tproj(t))..
    Q_EN('elpb_new',t,n) =g= 0.8 * mu('elpb_new',t,n) * K_EN('elpb_new',t,n);

$endif
