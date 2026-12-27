#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Fill the void of a DEM, in place, from an older DEM without leaving a step.

Only the cells that are empty in the DEM and inside the cutline are filled, so no
newer data is lost. Surveys differ by some metres; the difference is measured all
around the void and spread smoothly over it (Laplace's equation), and the older
DEM is moved by that much. The relief inside is the older one, the seam is closed.
"""
import argparse

import numpy as np
from osgeo import gdal
from scipy import sparse
from scipy.sparse.linalg import spsolve

gdal.UseExceptions()

NEIGHBOURS = ((0, 1), (0, -1), (1, 0), (-1, 0))


def spread(diff, void):
    """Smooth surface over the void that meets diff (NaN where unknown) around it."""
    row, col = np.where(void)
    count = len(row)
    index = np.full(void.shape, -1)
    index[void] = np.arange(count)
    weight = np.zeros(count)
    known = np.zeros(count)
    links = []
    for down, right in NEIGHBOURS:
        other = index[row + down, col + right]
        value = diff[row + down, col + right]
        inner = other >= 0
        border = ~inner & np.isfinite(value)
        weight += inner | border
        known[border] += value[border]
        links.append((np.flatnonzero(inner), other[inner]))
    rows = np.concatenate([link[0] for link in links])
    cols = np.concatenate([link[1] for link in links])
    matrix = sparse.diags(weight) - sparse.csr_matrix((np.ones(len(rows)), (rows, cols)), shape=(count, count))
    surface = np.zeros(void.shape)
    surface[void] = spsolve(matrix.tocsc(), known)
    return surface


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('-c', '--cutline', required=True, help='polygons around the void to fill')
    parser.add_argument('older', help='DEM to fill from, on the same grid')
    parser.add_argument('dem', help='DEM to be filled, in place')
    params = parser.parse_args()

    dem = gdal.Open(params.dem, gdal.GA_Update)
    band = dem.GetRasterBand(1)
    west, dx, _, north, _, dy = dem.GetGeoTransform()

    # The cutline as a mask, with a margin to see the data around the void
    cut = gdal.Warp('', params.older, format='MEM', srcSRS='EPSG:3826', dstSRS='EPSG:3826',
                    cutlineDSName=params.cutline, cropToCutline=True, xRes=dx, yRes=-dy,
                    resampleAlg='near')
    left, _, _, top, _, _ = cut.GetGeoTransform()
    col = int((left - west) // dx) - 2
    row = int((top - north) // dy) - 2
    cols, rows = cut.RasterXSize + 5, cut.RasterYSize + 5
    box = (west + col * dx, north + (row + rows) * dy, west + (col + cols) * dx, north + row * dy)

    def older(**cutline):
        data = gdal.Warp('', params.older, format='MEM', srcSRS='EPSG:3826', dstSRS='EPSG:3826',
                         outputBounds=box, width=cols, height=rows, resampleAlg='near',
                         outputType=gdal.GDT_Float64, dstNodata=-32767, **cutline).ReadAsArray()
        return np.where(data > -900, data, np.nan)

    data = band.ReadAsArray(col, row, cols, rows).astype(float)
    empty = data <= -900
    old = older()
    void = empty & np.isfinite(older(cutlineDSName=params.cutline))
    shift = spread(np.where(empty, np.nan, data - old), void)
    data[void] = (old + shift)[void]
    band.WriteArray(data, col, row)
    dem.FlushCache()
    print('%s: filled %d cells, moved by %.2fm on average (%.1f to %.1f)' % (
        params.dem, void.sum(), shift[void].mean(), shift[void].min(), shift[void].max()))


if __name__ == '__main__':
    main()
