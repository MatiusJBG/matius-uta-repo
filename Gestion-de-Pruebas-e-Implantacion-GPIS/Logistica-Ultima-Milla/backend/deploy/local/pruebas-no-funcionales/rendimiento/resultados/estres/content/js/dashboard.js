/*
   Licensed to the Apache Software Foundation (ASF) under one or more
   contributor license agreements.  See the NOTICE file distributed with
   this work for additional information regarding copyright ownership.
   The ASF licenses this file to You under the Apache License, Version 2.0
   (the "License"); you may not use this file except in compliance with
   the License.  You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
*/
var showControllersOnly = false;
var seriesFilter = "";
var filtersOnlySampleSeries = true;

/*
 * Add header in statistics table to group metrics by category
 * format
 *
 */
function summaryTableHeader(header) {
    var newRow = header.insertRow(-1);
    newRow.className = "tablesorter-no-sort";
    var cell = document.createElement('th');
    cell.setAttribute("data-sorter", false);
    cell.colSpan = 1;
    cell.innerHTML = "Requests";
    newRow.appendChild(cell);

    cell = document.createElement('th');
    cell.setAttribute("data-sorter", false);
    cell.colSpan = 3;
    cell.innerHTML = "Executions";
    newRow.appendChild(cell);

    cell = document.createElement('th');
    cell.setAttribute("data-sorter", false);
    cell.colSpan = 7;
    cell.innerHTML = "Response Times (ms)";
    newRow.appendChild(cell);

    cell = document.createElement('th');
    cell.setAttribute("data-sorter", false);
    cell.colSpan = 1;
    cell.innerHTML = "Throughput";
    newRow.appendChild(cell);

    cell = document.createElement('th');
    cell.setAttribute("data-sorter", false);
    cell.colSpan = 2;
    cell.innerHTML = "Network (KB/sec)";
    newRow.appendChild(cell);
}

/*
 * Populates the table identified by id parameter with the specified data and
 * format
 *
 */
function createTable(table, info, formatter, defaultSorts, seriesIndex, headerCreator) {
    var tableRef = table[0];

    // Create header and populate it with data.titles array
    var header = tableRef.createTHead();

    // Call callback is available
    if(headerCreator) {
        headerCreator(header);
    }

    var newRow = header.insertRow(-1);
    for (var index = 0; index < info.titles.length; index++) {
        var cell = document.createElement('th');
        cell.innerHTML = info.titles[index];
        newRow.appendChild(cell);
    }

    var tBody;

    // Create overall body if defined
    if(info.overall){
        tBody = document.createElement('tbody');
        tBody.className = "tablesorter-no-sort";
        tableRef.appendChild(tBody);
        var newRow = tBody.insertRow(-1);
        var data = info.overall.data;
        for(var index=0;index < data.length; index++){
            var cell = newRow.insertCell(-1);
            cell.innerHTML = formatter ? formatter(index, data[index]): data[index];
        }
    }

    // Create regular body
    tBody = document.createElement('tbody');
    tableRef.appendChild(tBody);

    var regexp;
    if(seriesFilter) {
        regexp = new RegExp(seriesFilter, 'i');
    }
    // Populate body with data.items array
    for(var index=0; index < info.items.length; index++){
        var item = info.items[index];
        if((!regexp || filtersOnlySampleSeries && !info.supportsControllersDiscrimination || regexp.test(item.data[seriesIndex]))
                &&
                (!showControllersOnly || !info.supportsControllersDiscrimination || item.isController)){
            if(item.data.length > 0) {
                var newRow = tBody.insertRow(-1);
                for(var col=0; col < item.data.length; col++){
                    var cell = newRow.insertCell(-1);
                    cell.innerHTML = formatter ? formatter(col, item.data[col]) : item.data[col];
                }
            }
        }
    }

    // Add support of columns sort
    table.tablesorter({sortList : defaultSorts});
}

$(document).ready(function() {

    // Customize table sorter default options
    $.extend( $.tablesorter.defaults, {
        theme: 'blue',
        cssInfoBlock: "tablesorter-no-sort",
        widthFixed: true,
        widgets: ['zebra']
    });

    var data = {"OkPercent": 92.05057152753723, "KoPercent": 7.949428472462764};
    var dataset = [
        {
            "label" : "FAIL",
            "data" : data.KoPercent,
            "color" : "#FF6347"
        },
        {
            "label" : "PASS",
            "data" : data.OkPercent,
            "color" : "#9ACD32"
        }];
    $.plot($("#flot-requests-summary"), dataset, {
        series : {
            pie : {
                show : true,
                radius : 1,
                label : {
                    show : true,
                    radius : 3 / 4,
                    formatter : function(label, series) {
                        return '<div style="font-size:8pt;text-align:center;padding:2px;color:white;">'
                            + label
                            + '<br/>'
                            + Math.round10(series.percent, -2)
                            + '%</div>';
                    },
                    background : {
                        opacity : 0.5,
                        color : '#000'
                    }
                }
            }
        },
        legend : {
            show : true
        }
    });

    // Creates APDEX table
    createTable($("#apdexTable"), {"supportsControllersDiscrimination": true, "overall": {"data": [0.32732940768964325, 500, 1500, "Total"], "isController": false}, "titles": ["Apdex", "T (Toleration threshold)", "F (Frustration threshold)", "Label"], "items": [{"data": [0.4959839357429719, 500, 1500, "GET /store/categories"], "isController": false}, {"data": [0.14160455940377029, 500, 1500, "POST /orders"], "isController": false}, {"data": [1.0, 500, 1500, "POST /auth/login (setUp)"], "isController": false}, {"data": [0.49039021549213746, 500, 1500, "GET /zones"], "isController": false}, {"data": [0.30068876452862675, 500, 1500, "GET /orders"], "isController": false}, {"data": [0.3017513637668676, 500, 1500, "GET /store/products"], "isController": false}]}, function(index, item){
        switch(index){
            case 0:
                item = item.toFixed(3);
                break;
            case 1:
            case 2:
                item = formatDuration(item);
                break;
        }
        return item;
    }, [[0, 0]], 3);

    // Create statistics table
    createTable($("#statisticsTable"), {"supportsControllersDiscrimination": true, "overall": {"data": ["Total", 11548, 918, 7.949428472462764, 2611.1033945271915, 3, 15720, 1341.5, 3717.600000000002, 15007.0, 15015.0, 46.05696099037622, 31230.522424657156, 24.932803270809984], "isController": false}, "titles": ["Label", "#Samples", "FAIL", "Error %", "Average", "Min", "Max", "Median", "90th pct", "95th pct", "99th pct", "Transactions/s", "Received", "Sent"], "items": [{"data": ["GET /store/categories", 1743, 141, 8.089500860585199, 2223.0022948938627, 3, 15017, 796.0, 6170.600000000077, 15007.0, 15014.0, 6.996628131021194, 3.9571126302083335, 3.4979142205563583], "isController": false}, {"data": ["POST /orders", 2281, 185, 8.110477860587462, 3137.6387549320402, 8, 15017, 1824.0, 3778.800000000004, 15006.9, 15014.18, 9.147674180779857, 6.919857810764258, 6.382118485139541], "isController": false}, {"data": ["POST /auth/login (setUp)", 1, 0, 0.0, 118.0, 118, 118, 118.0, 118.0, 118.0, 118.0, 8.474576271186441, 7.200079449152542, 2.226231461864407], "isController": false}, {"data": ["GET /zones", 1717, 127, 7.3966220151426905, 2076.1555037856733, 3, 15016, 780.0, 2191.2, 15005.0, 15014.0, 6.887781709068444, 4.63081924411911, 3.400939372878908], "isController": false}, {"data": ["GET /orders", 2323, 179, 7.705553164012054, 2629.8471803702087, 130, 15720, 1359.0, 3629.199999999995, 15007.0, 15015.0, 9.296276287092063, 31303.863359176474, 4.683779538587751], "isController": false}, {"data": ["GET /store/products", 3483, 286, 8.21131208728108, 2712.4211886304925, 6, 15017, 1193.0, 4480.999999999985, 15007.0, 15015.0, 13.95706689213828, 17.191559634854197, 7.093595566387232], "isController": false}]}, function(index, item){
        switch(index){
            // Errors pct
            case 3:
                item = item.toFixed(2) + '%';
                break;
            // Mean
            case 4:
            // Mean
            case 7:
            // Median
            case 8:
            // Percentile 1
            case 9:
            // Percentile 2
            case 10:
            // Percentile 3
            case 11:
            // Throughput
            case 12:
            // Kbytes/s
            case 13:
            // Sent Kbytes/s
                item = item.toFixed(2);
                break;
        }
        return item;
    }, [[0, 0]], 0, summaryTableHeader);

    // Create error table
    createTable($("#errorsTable"), {"supportsControllersDiscrimination": false, "titles": ["Type of error", "Number of errors", "% in errors", "% in all samples"], "items": [{"data": ["503/Service Unavailable", 7, 0.7625272331154684, 0.060616556979563564], "isController": false}, {"data": ["Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 911, 99.23747276688454, 7.888811915483201], "isController": false}]}, function(index, item){
        switch(index){
            case 2:
            case 3:
                item = item.toFixed(2) + '%';
                break;
        }
        return item;
    }, [[1, 1]]);

        // Create top5 errors by sampler
    createTable($("#top5ErrorsBySamplerTable"), {"supportsControllersDiscrimination": false, "overall": {"data": ["Total", 11548, 918, "Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 911, "503/Service Unavailable", 7, "", "", "", "", "", ""], "isController": false}, "titles": ["Sample", "#Samples", "#Errors", "Error", "#Errors", "Error", "#Errors", "Error", "#Errors", "Error", "#Errors", "Error", "#Errors"], "items": [{"data": ["GET /store/categories", 1743, 141, "Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 141, "", "", "", "", "", "", "", ""], "isController": false}, {"data": ["POST /orders", 2281, 185, "Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 178, "503/Service Unavailable", 7, "", "", "", "", "", ""], "isController": false}, {"data": [], "isController": false}, {"data": ["GET /zones", 1717, 127, "Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 127, "", "", "", "", "", "", "", ""], "isController": false}, {"data": ["GET /orders", 2323, 179, "Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 179, "", "", "", "", "", "", "", ""], "isController": false}, {"data": ["GET /store/products", 3483, 286, "Non HTTP response code: java.net.SocketTimeoutException/Non HTTP response message: Read timed out", 286, "", "", "", "", "", "", "", ""], "isController": false}]}, function(index, item){
        return item;
    }, [[0, 0]], 0);

});
