let data = {
    tunnels: [],
    routes: [],
    stakes: [],
    facilities: [],
    facilityTypes: []
};

let pagination = {
    stakes: {
        currentPage: 1,
        pageSize: 10
    },
    facilities: {
        currentPage: 1,
        pageSize: 10
    }
};

function downloadStakeTemplate() {
    const wsData = [
        ['所属线路', '桩号', '纬度', '经度'],
        ['左线', 'LK0+000', '39.909187', '116.397451']
    ];
    const ws = XLSX.utils.aoa_to_sheet(wsData);
    ws['!cols'] = [{wch: 15}, {wch: 15}, {wch: 18}, {wch: 18}];
    const wb = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(wb, ws, '百米桩');
    XLSX.writeFile(wb, '百米桩导入模板.xlsx');
}

function downloadFacilityTemplate() {
    const wsData = [
        ['设施名称', '所属线路', '桩号'],
        ['摄像机', '左线', 'LK0+100']
    ];
    const ws = XLSX.utils.aoa_to_sheet(wsData);
    ws['!cols'] = [{wch: 15}, {wch: 15}, {wch: 15}];
    const wb = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(wb, ws, '设施');
    XLSX.writeFile(wb, '设施导入模板.xlsx');
}

function getFacilityTypeName(typeId) {
    const type = data.facilityTypes.find(t => t.id === typeId);
    return type ? type.name : typeId;
}

async function loadDataFromAPI() {
    try {
        const response = await fetch('/api/data');
        const result = await response.json();
        if (result.success) {
            data = result.data;
            return true;
        }
        return false;
    } catch (e) {
        console.error('从API加载数据失败:', e);
        alert('无法连接到服务器，请确保服务器已启动！');
        return false;
    }
}

async function saveDataToAPI() {
    try {
        const response = await fetch('/api/data', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(data)
        });
        const result = await response.json();
        if (!result.success) {
            throw new Error(result.message);
        }
        return true;
    } catch (e) {
        console.error('保存数据到API失败:', e);
        alert('保存数据失败: ' + e.message);
        return false;
    }
}

async function init() {
    const success = await loadDataFromAPI();
    if (!success) return;
    initTabs();
    initForms();
    renderAll();
}

function initTabs() {
    const tabButtons = document.querySelectorAll('.tab-btn');
    tabButtons.forEach(button => {
        button.addEventListener('click', () => {
            const tabId = button.getAttribute('data-tab');
            tabButtons.forEach(btn => btn.classList.remove('active'));
            button.classList.add('active');
            document.querySelectorAll('.tab-content').forEach(content => {
                content.classList.remove('active');
            });
            document.getElementById(tabId).classList.add('active');
        });
    });
}

function renderAll() {
    pagination.stakes.currentPage = 1;
    pagination.facilities.currentPage = 1;
    
    renderTunnels();
    renderRoutes();
    renderStakes();
    renderFacilities();
    renderFacilityTypes();
    updateTunnelSelects();
    updateRouteSelects();
    updateFacilityTypeSelects();
}

function updateTunnelSelects() {
    const selects = ['routeTunnelSelectModal', 'facilityTunnelSelectModal'];
    selects.forEach(id => {
        const select = document.getElementById(id);
        if (select) {
            const currentValue = select.value;
            select.innerHTML = '<option value="">选择隧道</option>';
            data.tunnels.forEach(tunnel => {
                select.innerHTML += `<option value="${tunnel.id}">${tunnel.name}</option>`;
            });
            if (currentValue) select.value = currentValue;
        }
    });
}

function updateRouteSelects() {
    const selects = ['stakeRouteSelect', 'stakeRouteSelectModal', 'facilityRouteSelect', 'facilityRouteSelectModal'];
    selects.forEach(id => {
        const select = document.getElementById(id);
        if (select) {
            const currentValue = select.value;
            select.innerHTML = '<option value="">选择线路</option>';
            data.routes.forEach(route => {
                const tunnel = data.tunnels.find(t => t.id === route.tunnelId);
                select.innerHTML += `<option value="${route.id}">${tunnel ? tunnel.name + ' - ' : ''}${route.routeName}</option>`;
            });
            if (currentValue) select.value = currentValue;
        }
    });
}

function updateFacilityTypeSelects() {
    const selects = ['facilityTypeSelect', 'facilityTypeSelectModal'];
    selects.forEach(id => {
        const select = document.getElementById(id);
        if (select) {
            const currentValue = select.value;
            select.innerHTML = '<option value="">选择设施名称</option>';
            data.facilityTypes.forEach(ft => {
                select.innerHTML += `<option value="${ft.id}">${ft.name}</option>`;
            });
            if (currentValue) select.value = currentValue;
        }
    });
}

function updateFacilityStationPrefix() {
    const prefixEl = document.getElementById('facilityStationPrefix');
    const routeSelect = document.getElementById('facilityRouteSelectModal');
    if (!prefixEl || !routeSelect) return;
    const routeId = routeSelect.value;
    if (routeId) {
        const route = data.routes.find(r => r.id === routeId);
        if (route) {
            prefixEl.textContent = route.routeCode;
            prefixEl.style.color = '#333';
        }
    } else {
        prefixEl.textContent = '请先选择线路';
        prefixEl.style.color = '#999';
    }
}

function updateStakeStationPrefix() {
    const prefixEl = document.getElementById('stakeStationPrefix');
    const routeSelect = document.getElementById('stakeRouteSelectModal');
    if (!prefixEl || !routeSelect) return;
    const routeId = routeSelect.value;
    if (routeId) {
        const route = data.routes.find(r => r.id === routeId);
        if (route) {
            prefixEl.textContent = route.routeCode;
            prefixEl.style.color = '#333';
        }
    } else {
        prefixEl.textContent = '请先选择线路';
        prefixEl.style.color = '#999';
    }
}

function updateStakeTotalMeter() {
    const kmEl = document.getElementById('stakeStationKm');
    const meterEl = document.getElementById('stakeStationMeter');
    const totalEl = document.getElementById('stakeTotalMeter');
    if (!kmEl || !meterEl || !totalEl) return;
    const km = parseInt(kmEl.value) || 0;
    const meter = parseInt(meterEl.value) || 0;
    totalEl.value = km * 1000 + meter;
}

function parseStationCode(code) {
    const match = code.match(/^[A-Za-z]+(\d+)\+(\d+)$/);
    if (match) {
        return { km: parseInt(match[1]), meter: parseInt(match[2]) };
    }
    return { km: 0, meter: 0 };
}

function renderPagination(containerId, totalItems, currentPage, pageSize, onPageChange) {
    const container = document.getElementById(containerId);
    const totalPages = Math.ceil(totalItems / pageSize);
    
    if (totalPages <= 1) {
        container.innerHTML = '';
        return;
    }
    
    let html = '';
    html += `<button ${currentPage === 1 ? 'disabled' : ''} onclick="${onPageChange}(${currentPage - 1})">上一页</button>`;
    for (let i = 1; i <= totalPages; i++) {
        html += `<button class="${i === currentPage ? 'active' : ''}" onclick="${onPageChange}(${i})">${i}</button>`;
    }
    html += `<button ${currentPage === totalPages ? 'disabled' : ''} onclick="${onPageChange}(${currentPage + 1})">下一页</button>`;
    const startItem = (currentPage - 1) * pageSize + 1;
    const endItem = Math.min(currentPage * pageSize, totalItems);
    html += `<span class="page-info">显示 ${startItem}-${endItem} / 共 ${totalItems} 条</span>`;
    
    container.innerHTML = html;
}

function goToStakePage(page) {
    pagination.stakes.currentPage = page;
    renderStakes();
}

function goToFacilityPage(page) {
    pagination.facilities.currentPage = page;
    renderFacilities();
}

function generateId() {
    return 'id_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9);
}

function renderTunnels() {
    const tbody = document.getElementById('tunnelsTableBody');
    tbody.innerHTML = '';
    data.tunnels.forEach((tunnel, index) => {
        tbody.innerHTML += `
            <tr>
                <td>${index + 1}</td>
                <td>${tunnel.name}</td>
                <td class="actions">
                    <button class="btn btn-edit" onclick="editTunnel('${tunnel.id}')">编辑</button>
                    <button class="btn btn-danger" onclick="deleteTunnel('${tunnel.id}')">删除</button>
                </td>
            </tr>
        `;
    });
}

function openTunnelModal(tunnelId = null) {
    const modal = document.getElementById('tunnelModal');
    const title = document.getElementById('tunnelModalTitle');
    const form = document.getElementById('tunnelForm');
    form.reset();
    document.getElementById('tunnelId').value = '';
    if (tunnelId) {
        const tunnel = data.tunnels.find(t => t.id === tunnelId);
        if (tunnel) {
            title.textContent = '编辑隧道';
            document.getElementById('tunnelId').value = tunnel.id;
            document.getElementById('tunnelName').value = tunnel.name;
        }
    } else {
        title.textContent = '新增隧道';
    }
    modal.classList.add('show');
}

function closeTunnelModal() {
    document.getElementById('tunnelModal').classList.remove('show');
}

function editTunnel(id) {
    openTunnelModal(id);
}

async function deleteTunnel(id) {
    if (confirm('确定要删除这个隧道吗？关联的线路、百米桩和设施也会被删除！')) {
        data.tunnels = data.tunnels.filter(t => t.id !== id);
        data.routes = data.routes.filter(r => r.tunnelId !== id);
        const routeIdsToDelete = data.routes.filter(r => r.tunnelId === id).map(r => r.id);
        data.stakes = data.stakes.filter(s => !routeIdsToDelete.includes(s.routeId));
        data.facilities = data.facilities.filter(f => f.tunnelId !== id);
        await saveDataToAPI();
        renderAll();
    }
}

async function saveTunnel() {
    const id = document.getElementById('tunnelId').value;
    const name = document.getElementById('tunnelName').value.trim();
    if (!name) {
        alert('请输入隧道名称');
        return;
    }
    if (id) {
        const tunnel = data.tunnels.find(t => t.id === id);
        if (tunnel) {
            tunnel.name = name;
        }
    } else {
        data.tunnels.push({
            id: generateId(),
            name: name,
            createdAt: new Date().toISOString()
        });
    }
    await saveDataToAPI();
    renderAll();
    closeTunnelModal();
}

function renderRoutes() {
    const tunnelId = document.getElementById('routeTunnelSelect')?.value || '';
    const tbody = document.getElementById('routesTableBody');
    tbody.innerHTML = '';
    let routes = data.routes;
    if (tunnelId) {
        routes = routes.filter(r => r.tunnelId === tunnelId);
    }
    routes.sort((a, b) => a.sortNum - b.sortNum);
    routes.forEach((route, index) => {
        const tunnel = data.tunnels.find(t => t.id === route.tunnelId);
        tbody.innerHTML += `
            <tr>
                <td>${index + 1}</td>
                <td>${route.routeName}</td>
                <td>${route.routeCode || ''}</td>
                <td>${route.sortNum || ''}</td>
                <td class="actions">
                    <button class="btn btn-edit" onclick="editRoute('${route.id}')">编辑</button>
                    <button class="btn btn-danger" onclick="deleteRoute('${route.id}')">删除</button>
                </td>
            </tr>
        `;
    });
}

function openRouteModal(routeId = null) {
    const modal = document.getElementById('routeModal');
    const title = document.getElementById('routeModalTitle');
    const form = document.getElementById('routeForm');
    form.reset();
    document.getElementById('routeId').value = '';
    updateTunnelSelects();
    if (routeId) {
        const route = data.routes.find(r => r.id === routeId);
        if (route) {
            title.textContent = '编辑线路';
            document.getElementById('routeId').value = route.id;
            document.getElementById('routeTunnelSelectModal').value = route.tunnelId;
            document.getElementById('routeName').value = route.routeName;
            document.getElementById('routeCode').value = route.routeCode || '';
            document.getElementById('routeSortNum').value = route.sortNum || 1;
            document.getElementById('routeStartStation').value = route.startStation || 0;
            document.getElementById('routeEndStation').value = route.endStation || 1000;
        }
    } else {
        title.textContent = '新增线路';
        document.getElementById('routeSortNum').value = 1;
        document.getElementById('routeStartStation').value = 0;
        document.getElementById('routeEndStation').value = 1000;
    }
    modal.classList.add('show');
}

function closeRouteModal() {
    document.getElementById('routeModal').classList.remove('show');
}

function editRoute(id) {
    openRouteModal(id);
}

async function deleteRoute(id) {
    if (confirm('确定要删除这条线路吗？关联的百米桩和设施也会被删除！')) {
        data.routes = data.routes.filter(r => r.id !== id);
        data.stakes = data.stakes.filter(s => s.routeId !== id);
        data.facilities = data.facilities.filter(f => f.routeId !== id);
        await saveDataToAPI();
        renderAll();
    }
}

async function saveRoute() {
    const id = document.getElementById('routeId').value;
    const tunnelId = document.getElementById('routeTunnelSelectModal').value;
    const routeName = document.getElementById('routeName').value.trim();
    const routeCode = document.getElementById('routeCode').value.trim();
    const sortNum = parseInt(document.getElementById('routeSortNum').value);
    const startStation = parseFloat(document.getElementById('routeStartStation').value);
    const endStation = parseFloat(document.getElementById('routeEndStation').value);
    if (!tunnelId || !routeName) {
        alert('请填写完整信息');
        return;
    }
    if (id) {
        const route = data.routes.find(r => r.id === id);
        if (route) {
            route.tunnelId = tunnelId;
            route.routeName = routeName;
            route.routeCode = routeCode;
            route.sortNum = sortNum;
            route.startStation = startStation;
            route.endStation = endStation;
        }
    } else {
        data.routes.push({
            id: generateId(),
            tunnelId: tunnelId,
            routeName: routeName,
            routeCode: routeCode,
            sortNum: sortNum,
            startStation: startStation,
            endStation: endStation,
            createdAt: new Date().toISOString()
        });
    }
    await saveDataToAPI();
    renderAll();
    closeRouteModal();
}

function renderStakes() {
    const routeId = document.getElementById('stakeRouteSelect')?.value || '';
    const tbody = document.getElementById('stakesTableBody');
    tbody.innerHTML = '';
    let stakes = data.stakes;
    if (routeId) {
        stakes = stakes.filter(s => s.routeId === routeId);
    }
    // 按照线路、桩号排序
    stakes.sort((a, b) => {
        const routeA = data.routes.find(r => r.id === a.routeId);
        const routeB = data.routes.find(r => r.id === b.routeId);
        const routeNameA = routeA ? routeA.routeName : '';
        const routeNameB = routeB ? routeB.routeName : '';
        
        // 先按线路名称排序
        if (routeNameA !== routeNameB) {
            return routeNameA.localeCompare(routeNameB, 'zh');
        }
        
        // 再按桩号排序
        return (a.stationCode || '').localeCompare(b.stationCode || '');
    });
    
    const { currentPage, pageSize } = pagination.stakes;
    const startIndex = (currentPage - 1) * pageSize;
    const endIndex = startIndex + pageSize;
    const pageData = stakes.slice(startIndex, endIndex);
    
    pageData.forEach((stake, index) => {
        const route = data.routes.find(r => r.id === stake.routeId);
        const routeName = route ? route.routeName : '';
        tbody.innerHTML += `
            <tr>
                <td>${startIndex + index + 1}</td>
                <td>${routeName}</td>
                <td>${stake.stationCode}</td>
                <td>${stake.totalMeter}</td>
                <td>${stake.longitude || ''}</td>
                <td>${stake.latitude || ''}</td>
                <td class="actions">
                    <button class="btn btn-edit" onclick="editStake('${stake.id}')">编辑</button>
                    <button class="btn btn-danger" onclick="deleteStake('${stake.id}')">删除</button>
                </td>
            </tr>
        `;
    });
    
    renderPagination('stakesPagination', stakes.length, currentPage, pageSize, 'goToStakePage');
}

function openStakeModal(stakeId = null) {
    const modal = document.getElementById('stakeModal');
    const title = document.getElementById('stakeModalTitle');
    const form = document.getElementById('stakeForm');
    form.reset();
    document.getElementById('stakeId').value = '';
    updateRouteSelects();
    document.getElementById('stakeStationKm').value = '';
    document.getElementById('stakeStationMeter').value = '';
    document.getElementById('stakeTotalMeter').value = '0';
    updateStakeStationPrefix();
    if (stakeId) {
        const stake = data.stakes.find(s => s.id === stakeId);
        if (stake) {
            title.textContent = '编辑百米桩';
            document.getElementById('stakeId').value = stake.id;
            document.getElementById('stakeRouteSelectModal').value = stake.routeId;
            updateStakeStationPrefix();
            const parsed = parseStationCode(stake.stationCode);
            document.getElementById('stakeStationKm').value = parsed.km;
            document.getElementById('stakeStationMeter').value = parsed.meter;
            document.getElementById('stakeLongitude').value = stake.longitude || '';
            document.getElementById('stakeLatitude').value = stake.latitude || '';
            updateStakeTotalMeter();
        }
    } else {
        title.textContent = '新增百米桩';
    }
    modal.classList.add('show');
}

function closeStakeModal() {
    document.getElementById('stakeModal').classList.remove('show');
}

function editStake(id) {
    openStakeModal(id);
}

async function deleteStake(id) {
    if (confirm('确定要删除这个百米桩吗？')) {
        data.stakes = data.stakes.filter(s => s.id !== id);
        await saveDataToAPI();
        renderAll();
    }
}

async function saveStake() {
    const id = document.getElementById('stakeId').value;
    const routeId = document.getElementById('stakeRouteSelectModal').value;
    const km = document.getElementById('stakeStationKm').value.trim();
    const meter = document.getElementById('stakeStationMeter').value.trim();
    let longitude = document.getElementById('stakeLongitude').value;
    let latitude = document.getElementById('stakeLatitude').value;
    longitude = longitude ? parseFloat(longitude) : null;
    latitude = latitude ? parseFloat(latitude) : null;
    if (!routeId || !km || !meter) {
        alert('请填写完整信息');
        return;
    }
    const route = data.routes.find(r => r.id === routeId);
    if (!route) {
        alert('请选择有效的线路');
        return;
    }
    const kmNum = parseInt(km);
    const meterNum = parseInt(meter);
    const stationCode = `${route.routeCode}${kmNum}+${String(meterNum).padStart(3, '0')}`;
    const totalMeter = kmNum * 1000 + meterNum;
    if (id) {
        const stake = data.stakes.find(s => s.id === id);
        if (stake) {
            stake.routeId = routeId;
            stake.stationCode = stationCode;
            stake.totalMeter = totalMeter;
            stake.longitude = longitude;
            stake.latitude = latitude;
        }
    } else {
        data.stakes.push({
            id: generateId(),
            routeId: routeId,
            stationCode: stationCode,
            totalMeter: totalMeter,
            longitude: longitude,
            latitude: latitude,
            createdAt: new Date().toISOString()
        });
    }
    await saveDataToAPI();
    renderAll();
    closeStakeModal();
}

function importStakes(event) {
    const file = event.target.files[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = async function(e) {
        try {
            const data_bin = new Uint8Array(e.target.result);
            const workbook = XLSX.read(data_bin, { type: 'array' });
            const sheetName = workbook.SheetNames[0];
            const sheet = workbook.Sheets[sheetName];
            const rows = XLSX.utils.sheet_to_json(sheet, { header: 1 });
            if (rows.length < 2) {
                alert('Excel文件中没有数据');
                event.target.value = '';
                return;
            }
            const headerRow = rows[0];
            let routeColIdx = -1, stationColIdx = -1, latColIdx = -1, lngColIdx = -1;
            for (let i = 0; i < headerRow.length; i++) {
                const h = String(headerRow[i] || '').trim();
                if (h.includes('线路') || h.includes('route')) routeColIdx = i;
                if (h.includes('桩号') || h.includes('station')) stationColIdx = i;
                if (h.includes('纬度') || h.includes('lat')) latColIdx = i;
                if (h.includes('经度') || h.includes('lng') || h.includes('lon')) lngColIdx = i;
            }
            if (routeColIdx === -1 && stationColIdx === -1 && latColIdx === -1) {
                if (rows[1] && rows[1].length >= 4) {
                    routeColIdx = 0;
                    stationColIdx = 1;
                    latColIdx = 2;
                    lngColIdx = 3;
                }
            }
            if (routeColIdx === -1 || stationColIdx === -1 || latColIdx === -1) {
                alert('未能识别Excel列，请确保包含：所属线路、桩号、纬度');
                event.target.value = '';
                return;
            }
            const routeMap = {};
            data.routes.forEach(r => {
                routeMap[r.routeName] = r;
                const tunnel = data.tunnels.find(t => t.id === r.tunnelId);
                if (tunnel) routeMap[tunnel.name + ' - ' + r.routeName] = r;
            });
            let count = 0;
            for (let i = 1; i < rows.length; i++) {
                const row = rows[i];
                if (!row || row.every(c => !c)) continue;
                const routeName = String(row[routeColIdx] || '').trim();
                const stationCode = String(row[stationColIdx] || '').trim();
                const lat = parseFloat(row[latColIdx]);
                const lng = lngColIdx >= 0 ? parseFloat(row[lngColIdx]) : null;
                if (!routeName || !stationCode || isNaN(lat)) continue;
                const route = routeMap[routeName];
                if (!route) continue;
                const parsed = parseStationCode(stationCode);
                const totalMeter = parsed.km * 1000 + parsed.meter;
                data.stakes.push({
                    id: generateId(),
                    routeId: route.id,
                    stationCode: stationCode,
                    totalMeter: totalMeter,
                    latitude: lat,
                    longitude: lng,
                    createdAt: new Date().toISOString()
                });
                count++;
            }
            if (count > 0) {
                await saveDataToAPI();
                renderAll();
                alert('成功导入 ' + count + ' 个百米桩！');
            } else {
                alert('没有找到有效的百米桩数据，请检查线路名称是否匹配');
            }
        } catch (err) {
            alert('Excel解析失败：' + err.message);
        }
        event.target.value = '';
    };
    reader.readAsArrayBuffer(file);
}

function importFacilities(event) {
    const file = event.target.files[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = async function(e) {
        try {
            const data_bin = new Uint8Array(e.target.result);
            const workbook = XLSX.read(data_bin, { type: 'array' });
            const sheetName = workbook.SheetNames[0];
            const sheet = workbook.Sheets[sheetName];
            const rows = XLSX.utils.sheet_to_json(sheet, { header: 1 });
            if (rows.length < 2) {
                alert('Excel文件中没有数据');
                event.target.value = '';
                return;
            }
            const headerRow = rows[0];
            let typeColIdx = -1, routeColIdx = -1, stationColIdx = -1;
            for (let i = 0; i < headerRow.length; i++) {
                const h = String(headerRow[i] || '').trim();
                if (h.includes('设施名称') || h.includes('名称') || h === 'type') typeColIdx = i;
                if (h.includes('线路') || h.includes('route')) routeColIdx = i;
                if (h.includes('桩号') || h.includes('station')) stationColIdx = i;
            }
            if (typeColIdx === -1 && routeColIdx === -1 && stationColIdx === -1) {
                if (rows[1] && rows[1].length >= 3) {
                    typeColIdx = 0;
                    routeColIdx = 1;
                    stationColIdx = 2;
                }
            }
            if (typeColIdx === -1 || routeColIdx === -1 || stationColIdx === -1) {
                alert('未能识别Excel列，请确保包含：设施名称、所属线路、桩号');
                event.target.value = '';
                return;
            }
            let count = 0;
            const typeMap = {};
            data.facilityTypes.forEach(ft => { typeMap[ft.name] = ft.id; typeMap[ft.id] = ft.id; });
            const routeMap = {};
            data.routes.forEach(r => {
                routeMap[r.routeName] = r.id;
                const tunnel = data.tunnels.find(t => t.id === r.tunnelId);
                if (tunnel) routeMap[tunnel.name + ' - ' + r.routeName] = r.id;
            });
            for (let i = 1; i < rows.length; i++) {
                const row = rows[i];
                if (!row || row.every(c => !c)) continue;
                const typeName = String(row[typeColIdx] || '').trim();
                const routeName = String(row[routeColIdx] || '').trim();
                const stationCode = String(row[stationColIdx] || '').trim();
                if (!typeName || !routeName || !stationCode) continue;
                const typeId = typeMap[typeName];
                const routeId = routeMap[routeName];
                if (!typeId || !routeId) continue;
                const route = data.routes.find(r => r.id === routeId);
                data.facilities.push({
                    id: generateId(),
                    tunnelId: route.tunnelId,
                    routeId: routeId,
                    type: typeId,
                    stationCode: stationCode,
                    createdAt: new Date().toISOString()
                });
                count++;
            }
            if (count > 0) {
                await saveDataToAPI();
                renderAll();
                alert('成功导入 ' + count + ' 个设施！');
            } else {
                alert('没有找到有效的设施数据，请检查设施名称和线路名称是否匹配');
            }
        } catch (err) {
            alert('Excel解析失败：' + err.message);
        }
        event.target.value = '';
    };
    reader.readAsArrayBuffer(file);
}

function renderFacilityTypes() {
    const tbody = document.getElementById('facilityTypesTableBody');
    tbody.innerHTML = '';
    data.facilityTypes.forEach((ft, index) => {
        tbody.innerHTML += `
            <tr>
                <td>${index + 1}</td>
                <td>${ft.name}</td>
                <td class="actions">
                    <button class="btn btn-danger" onclick="deleteFacilityType('${ft.id}')">删除</button>
                </td>
            </tr>
        `;
    });
}

function openFacilityTypeModal(facilityTypeId = null) {
    const modal = document.getElementById('facilityTypeModal');
    const title = document.getElementById('facilityTypeModalTitle');
    const form = document.getElementById('facilityTypeForm');
    form.reset();
    document.getElementById('facilityTypeId').value = '';
    if (facilityTypeId) {
        const ft = data.facilityTypes.find(t => t.id === facilityTypeId);
        if (ft) {
            title.textContent = '编辑设施名称';
            document.getElementById('facilityTypeId').value = ft.id;
            document.getElementById('facilityTypeName').value = ft.name;
        }
    } else {
        title.textContent = '新增设施名称';
    }
    modal.classList.add('show');
}

function closeFacilityTypeModal() {
    document.getElementById('facilityTypeModal').classList.remove('show');
}

async function saveFacilityType() {
    const id = document.getElementById('facilityTypeId').value;
    const name = document.getElementById('facilityTypeName').value.trim();
    if (!name) {
        alert('请填写设施名称');
        return;
    }
    if (id) {
        const ft = data.facilityTypes.find(t => t.id === id);
        if (ft) {
            ft.name = name;
        }
    } else {
        const newId = 'ft_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9);
        data.facilityTypes.push({
            id: newId,
            name: name
        });
    }
    await saveDataToAPI();
    renderAll();
    closeFacilityTypeModal();
}

async function deleteFacilityType(id) {
    const hasFacilities = data.facilities.some(f => f.type === id);
    if (hasFacilities) {
        alert('这个设施名称还有设施在使用，不能删除！');
        return;
    }
    if (confirm('确定要删除这个设施名称吗？')) {
        data.facilityTypes = data.facilityTypes.filter(t => t.id !== id);
        await saveDataToAPI();
        renderAll();
    }
}

function renderFacilities() {
    const routeId = document.getElementById('facilityRouteSelect')?.value || '';
    const type = document.getElementById('facilityTypeSelect')?.value || '';
    const tbody = document.getElementById('facilitiesTableBody');
    tbody.innerHTML = '';
    let facilities = [...data.facilities];
    facilities.sort((a, b) => {
        const typeNameA = getFacilityTypeName(a.type);
        const typeNameB = getFacilityTypeName(b.type);
        if (typeNameA !== typeNameB) return typeNameA.localeCompare(typeNameB, 'zh');
        const routeA = data.routes.find(r => r.id === a.routeId);
        const routeB = data.routes.find(r => r.id === b.routeId);
        const routeNameA = routeA ? routeA.routeName : '';
        const routeNameB = routeB ? routeB.routeName : '';
        if (routeNameA !== routeNameB) return routeNameA.localeCompare(routeNameB, 'zh');
        return (a.stationCode || '').localeCompare(b.stationCode || '');
    });
    if (routeId) {
        facilities = facilities.filter(f => f.routeId === routeId);
    }
    if (type) {
        facilities = facilities.filter(f => f.type === type);
    }
    
    const { currentPage, pageSize } = pagination.facilities;
    const startIndex = (currentPage - 1) * pageSize;
    const endIndex = startIndex + pageSize;
    const pageData = facilities.slice(startIndex, endIndex);
    
    pageData.forEach((facility, index) => {
        const route = data.routes.find(r => r.id === facility.routeId);
        const routeName = route ? route.routeName : '';
        tbody.innerHTML += `
            <tr>
                <td>${startIndex + index + 1}</td>
                <td>${getFacilityTypeName(facility.type)}</td>
                <td>${routeName}</td>
                <td>${facility.stationCode}</td>
                <td class="actions">
                    <button class="btn btn-edit" onclick="editFacility('${facility.id}')">编辑</button>
                    <button class="btn btn-danger" onclick="deleteFacility('${facility.id}')">删除</button>
                </td>
            </tr>
        `;
    });
    
    renderPagination('facilitiesPagination', facilities.length, currentPage, pageSize, 'goToFacilityPage');
}

function openFacilityModal(facilityId = null) {
    const modal = document.getElementById('facilityModal');
    const title = document.getElementById('facilityModalTitle');
    const form = document.getElementById('facilityForm');
    form.reset();
    document.getElementById('facilityId').value = '';
    updateRouteSelects();
    updateFacilityTypeSelects();
    document.getElementById('facilityStationKm').value = '';
    document.getElementById('facilityStationMeter').value = '';
    updateFacilityStationPrefix();
    if (facilityId) {
        const facility = data.facilities.find(f => f.id === facilityId);
        if (facility) {
            title.textContent = '编辑设施';
            document.getElementById('facilityId').value = facility.id;
            document.getElementById('facilityTunnelSelectModal').value = facility.tunnelId;
            document.getElementById('facilityRouteSelectModal').value = facility.routeId;
            document.getElementById('facilityTypeSelectModal').value = facility.type;
            updateFacilityStationPrefix();
            const parsed = parseStationCode(facility.stationCode);
            document.getElementById('facilityStationKm').value = parsed.km;
            document.getElementById('facilityStationMeter').value = parsed.meter;
        }
    } else {
        title.textContent = '新增设施';
    }
    modal.classList.add('show');
}

function closeFacilityModal() {
    document.getElementById('facilityModal').classList.remove('show');
}

function editFacility(id) {
    openFacilityModal(id);
}

async function deleteFacility(id) {
    if (confirm('确定要删除这个设施吗？')) {
        data.facilities = data.facilities.filter(f => f.id !== id);
        await saveDataToAPI();
        renderAll();
    }
}

async function saveFacility() {
    const id = document.getElementById('facilityId').value;
    const routeId = document.getElementById('facilityRouteSelectModal').value;
    const type = document.getElementById('facilityTypeSelectModal').value;
    const km = document.getElementById('facilityStationKm').value.trim();
    const meter = document.getElementById('facilityStationMeter').value.trim();
    if (!routeId || !type || !km || !meter) {
        alert('请填写完整信息');
        return;
    }
    const route = data.routes.find(r => r.id === routeId);
    if (!route) {
        alert('请选择有效的线路');
        return;
    }
    const tunnelId = route.tunnelId;
    const kmNum = parseInt(km);
    const meterNum = parseInt(meter);
    const stationCode = `${route.routeCode}${kmNum}+${String(meterNum).padStart(3, '0')}`;
    if (id) {
        const facility = data.facilities.find(f => f.id === id);
        if (facility) {
            facility.tunnelId = tunnelId;
            facility.routeId = routeId;
            facility.type = type;
            facility.stationCode = stationCode;
        }
    } else {
        data.facilities.push({
            id: generateId(),
            tunnelId: tunnelId,
            routeId: routeId,
            type: type,
            stationCode: stationCode,
            createdAt: new Date().toISOString()
        });
    }
    await saveDataToAPI();
    renderAll();
    closeFacilityModal();
}

async function exportAllData() {
    const status = document.getElementById('exportStatus');
    status.innerHTML = '🔄 正在生成数据...';
    
    try {
        const postData = {
            'tunnels.json': data.tunnels,
            'routes.json': data.routes,
            'stakes.json': data.stakes,
            'facilities.json': data.facilities,
            'facilityTypes.json': data.facilityTypes
        };
        
        const response = await fetch('/save-data', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(postData)
        });
        
        const result = await response.json();
        
        if (result.success) {
            status.innerHTML = `✅ ${result.message}！<br><br><small>文件已保存到服务器 data/ 目录。</small>`;
            return;
        }
    } catch (e) {
        console.error('导出失败:', e);
    }
    
    downloadDataFiles({
        'tunnels.json': data.tunnels,
        'routes.json': data.routes,
        'stakes.json': data.stakes,
        'facilities.json': data.facilities,
        'facilityTypes.json': data.facilityTypes
    }, status);
}

function downloadDataFiles(postData, status) {
    let count = 0;
    Object.entries(postData).forEach(([filename, fileData]) => {
        const blob = new Blob([JSON.stringify(fileData, null, 2)], { type: 'application/json' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = filename;
        a.style.display = 'none';
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
        count++;
    });
    status.innerHTML = `✅ 已下载 ${count} 个文件！<br><br><small>请将这些文件放入服务器 data/ 目录。</small>`;
}

function initForms() {
    document.getElementById('tunnelForm').addEventListener('submit', function(e) {
        e.preventDefault();
        saveTunnel();
    });
    document.getElementById('routeForm').addEventListener('submit', function(e) {
        e.preventDefault();
        saveRoute();
    });
    document.getElementById('stakeForm').addEventListener('submit', function(e) {
        e.preventDefault();
        saveStake();
    });
    document.getElementById('facilityForm').addEventListener('submit', function(e) {
        e.preventDefault();
        saveFacility();
    });
    document.getElementById('facilityTypeForm').addEventListener('submit', function(e) {
        e.preventDefault();
        saveFacilityType();
    });
    document.getElementById('routeTunnelSelect')?.addEventListener('change', renderRoutes);
    document.getElementById('stakeRouteSelect')?.addEventListener('change', function() {
        pagination.stakes.currentPage = 1;
        renderStakes();
    });
    document.getElementById('stakeRouteSelectModal')?.addEventListener('change', updateStakeStationPrefix);
    document.getElementById('stakeStationKm')?.addEventListener('input', updateStakeTotalMeter);
    document.getElementById('stakeStationMeter')?.addEventListener('input', updateStakeTotalMeter);
    document.getElementById('facilityRouteSelect')?.addEventListener('change', function() {
        pagination.facilities.currentPage = 1;
        renderFacilities();
    });
    document.getElementById('facilityTypeSelect')?.addEventListener('change', function() {
        pagination.facilities.currentPage = 1;
        renderFacilities();
    });
    document.getElementById('facilityRouteSelectModal')?.addEventListener('change', updateFacilityStationPrefix);
}

document.addEventListener('DOMContentLoaded', init);
