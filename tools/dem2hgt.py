#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Resample DEMs, once and cubic, straight from their own grids to HGT tiles.

Each source may have its own projection; its sea must be 0, not nodata. Inside a
source's bounding box a tile is 0 where there is no land, elsewhere it is void.
"""
import argparse
import multiprocessing
import os
import re

import numpy as np
from osgeo import gdal, osr

gdal.UseExceptions()
osr.UseExceptions()

VOID = -32768


def bounds(path):
    """The box of the source in WGS84, as gdalwarp would make it."""
    wgs84 = osr.SpatialReference()
    wgs84.ImportFromEPSG(4326)
    wgs84.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    source = gdal.Open(path)
    vrt = gdal.AutoCreateWarpedVRT(source, None, wgs84.ExportToWkt())
    west, dx, _, north, _, dy = vrt.GetGeoTransform()
    return west, north + dy * vrt.RasterYSize, west + dx * vrt.RasterXSize, north


def build(job):
    tile, samples, outdir, sources = job
    ns, lat, ew, lon = re.fullmatch(r'([NS])(\d\d)([EW])(\d\d\d)', tile).groups()
    south = int(lat) * (1 if ns == 'N' else -1)
    west = int(lon) * (1 if ew == 'E' else -1)
    step = 1 / (samples - 1)
    half = step / 2  # HGT samples are nodes, on the edges of the tile too
    extent = (west - half, south - half, west + 1 + half, south + 1 + half)
    lons = west + np.arange(samples) * step
    lats = south + 1 - np.arange(samples) * step

    out = np.full((samples, samples), np.nan)
    for path, box in sources:
        if box[0] > extent[2] or box[2] < extent[0] or box[1] > extent[3] or box[3] < extent[1]:
            continue
        inside = np.outer((lats >= box[1] - 1e-9) & (lats <= box[3] + 1e-9),
                          (lons >= box[0] - 1e-9) & (lons <= box[2] + 1e-9))
        warped = gdal.Warp('', path, format='MEM', dstSRS='EPSG:4326', outputBounds=extent,
                           width=samples, height=samples, resampleAlg='cubic', srcNodata='None',
                           dstNodata=-9999, outputType=gdal.GDT_Float32,
                           workingType=gdal.GDT_Float64,
                           errorThreshold=0).ReadAsArray()  # exact; tiles agree on their edges to 1m (rounding)
        # A tile that ends with its source has its last row or column on the very
        # edge, where nothing can be read: repeat the one before
        if abs(lats[-1] - box[1]) < 1e-9:
            warped[-1] = np.where(warped[-1] > -9000, warped[-1], warped[-2])
        if abs(lons[-1] - box[2]) < 1e-9:
            warped[:, -1] = np.where(warped[:, -1] > -9000, warped[:, -1], warped[:, -2])
        # Cubic may dip under 0 beside a sea cliff
        land = np.where(warped > -9000, np.maximum(warped, 0), 0)
        out[inside] = np.fmax(out[inside], land[inside])

    data = np.where(np.isnan(out), VOID, np.rint(out)).astype('>i2')
    data.tofile(os.path.join(outdir, tile + '.hgt'))
    return tile


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('-s', '--samples', type=int, required=True, help='3601 (1") or 1201 (3")')
    parser.add_argument('-t', '--tiles', required=True, help='such as "N24E120 N24E121"')
    parser.add_argument('-o', '--outdir', required=True)
    parser.add_argument('-j', '--jobs', type=int, default=8)
    parser.add_argument('sources', nargs='+')
    params = parser.parse_args()
    os.makedirs(params.outdir, exist_ok=True)
    sources = [(path, bounds(path)) for path in params.sources]
    jobs = [(tile, params.samples, params.outdir, sources) for tile in params.tiles.split()]
    with multiprocessing.Pool(params.jobs) as pool:
        for tile in pool.imap_unordered(build, jobs):
            print(tile)


if __name__ == '__main__':
    main()
