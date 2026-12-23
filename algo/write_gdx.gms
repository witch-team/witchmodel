*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - algo/write_gdx.gms
* Write output GDX
*-------------------------------------------------------------------------------

execute_unload '%resdir%%outgdx%.gdx'

* convergence items
$batinclude 'algo/conv' gdx_items

* equations
$batinclude 'algo/write_gdx_eql' %coalitions%

* declared items
$batinclude modules 'gdx_items'
$batinclude modules 'tfpgdx_items'

;

$ifthen.c set dynamic_calibration

execute_unload '%tfpoutgdx%'

* declared items
$batinclude modules 'tfpgdx_items'

;

$endif.c

$batinclude report 'txtgdx'