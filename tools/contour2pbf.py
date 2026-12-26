#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Convert gdal_contour output (WGS84 lines with a height field) to an OSM PBF.

Nodes are streamed straight to the writer and only a small record per way is
kept in memory, so the whole of Taiwan fits without the RAM ogr2osm needs.
The tagging is the same as pyhgtmap's.
"""
import argparse
import os
import sys

import osmium
from osgeo import ogr

ogr.UseExceptions()


def simplify(geom, epsilon, drop_collapsed=False):
    """Simplify a line, but never let a small closed ring (a summit) collapse.

    With drop_collapsed such a ring gives no points: a label line has no use for it.
    """
    if epsilon <= 0:
        return geom.GetPoints()
    simple = geom.Simplify(epsilon).GetPoints() or []
    if len(simple) >= (4 if geom.IsRing() else 2):
        return simple
    return [] if drop_collapsed else geom.GetPoints()


def lines_of(geom):
    if geom.GetGeometryCount() == 0:
        yield geom
    for i in range(geom.GetGeometryCount()):
        yield geom.GetGeometryRef(i)


def category(height, medium, major):
    if height % major == 0:
        return 'elevation_major'
    if height % medium == 0:
        return 'elevation_medium'
    return 'elevation_minor'


def convert(params):
    source = ogr.Open(params.infile)
    layer = source.GetLayer(0)
    if os.path.exists(params.outfile):
        os.remove(params.outfile)
    writer = osmium.SimpleWriter(params.outfile)
    node = osmium.osm.mutable.Node
    next_id = 1
    ways = []  # (height, first node id, number of nodes, closed)

    for feature in layer:
        height = int(round(feature.GetField(params.attribute)))
        geometry = feature.GetGeometryRef()
        if height <= 0 or height % params.interval or geometry is None:  # sea level, same as --no-zero-contour
            continue
        for line in lines_of(geometry):
            if line.GetPointCount() < 2:
                continue
            points = simplify(line, params.epsilon, params.drop_collapsed)
            if not points:
                continue
            closed = len(points) > 3 and points[0][:2] == points[-1][:2]
            if closed:
                points = points[:-1]
            for point in points:
                writer.add_node(node(id=next_id, location=(point[0], point[1])))
                next_id += 1
            ways.append((height, next_id - len(points), len(points), closed))

    way_id = 1
    step = params.max_nodes - 1  # consecutive pieces share one node
    for height, first, count, closed in ways:
        refs = list(range(first, first + count))
        if closed:
            refs.append(first)
        tags = {
            'ele': str(height),
            'contour': 'elevation',
            params.cat_tag: category(height, params.medium, params.major),
        }
        for start in range(0, len(refs) - 1, step):
            writer.add_way(osmium.osm.mutable.Way(
                id=way_id, nodes=refs[start:start + params.max_nodes], tags=tags))
            way_id += 1
    writer.close()
    print('%s: %d nodes, %d ways' % (params.outfile, next_id - 1, way_id - 1), file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('-a', '--attribute', default='height', help='height field (default=%(default)s)')
    parser.add_argument('-m', '--medium', type=int, default=100, help='default=%(default)s')
    parser.add_argument('-M', '--major', type=int, default=500, help='default=%(default)s')
    parser.add_argument('-t', '--cat_tag', default='contour_ext', help='default=%(default)s')
    parser.add_argument('-e', '--epsilon', type=float, default=0.00001,
                        help='simplification tolerance in degrees, 0 to disable (default=%(default)s)')
    parser.add_argument('-i', '--interval', type=int, default=1,
                        help='keep only the multiples of this height (default: every line)')
    parser.add_argument('--drop-collapsed', action='store_true',
                        help='drop the rings smaller than the tolerance (for label lines)')
    parser.add_argument('--max-nodes', type=int, default=2000, help='nodes per way (default=%(default)s)')
    parser.add_argument('infile')
    parser.add_argument('outfile')
    convert(parser.parse_args())


if __name__ == '__main__':
    main()
