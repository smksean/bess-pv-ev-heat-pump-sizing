# Input data attribution

The two `data/id01_*_MATLAB.csv` files are derived from the id01 energy and mobility records in:

Avgoloupis, D., Michalakopoulos, V., Sarmas, E., Marinakis, V., Couto, M., Coccia, A. and Jimenez, M. *Residential energy dataset with electric vehicles, photovoltaic generation and tariff variability in Ireland*. Figshare, version 7. https://doi.org/10.6084/m9.figshare.30294478

The source dataset identifies its data licence as **CC BY 4.0**. Credit for the measurements and original processed records belongs to the dataset authors. These two files select August–December 2021 for household id01. The energy table marks complete streams, screens physically inconsistent component values, and calculates `reconstructed_demand_kWh = grid import - grid export + PV + battery discharge - battery charge`. Invalid demand estimates remain blank. The EV table selects events starting in the same period. The source authors' data and this derived input should not be mistaken for measurements made by the repository author.

The associated data paper is https://doi.org/10.1038/s41597-026-07186-3. Its article licence is separate from the dataset licence.
