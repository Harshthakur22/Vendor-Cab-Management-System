// API Configuration
const API_BASE = 'http://localhost:8081/api';
let authToken = localStorage.getItem('authToken');
let currentUser = JSON.parse(localStorage.getItem('currentUser') || '{}');

// Initialize App
document.addEventListener('DOMContentLoaded', () => {
    if (authToken) {
        showApp();
        loadDashboard();
    } else {
        showLogin();
    }
    
    setupEventListeners();
});

// Event Listeners
function setupEventListeners() {
    document.getElementById('loginForm').addEventListener('submit', handleLogin);
    document.getElementById('logoutBtn').addEventListener('click', handleLogout);
    
    // Navigation
    document.querySelectorAll('.nav-item').forEach(item => {
        item.addEventListener('click', (e) => {
            e.preventDefault();
            const page = item.dataset.page;
            navigateToPage(page);
        });
    });
}

// Authentication
async function handleLogin(e) {
    e.preventDefault();
    const username = document.getElementById('username').value;
    const password = document.getElementById('password').value;
    const errorDiv = document.getElementById('loginError');
    const submitBtn = e.target.querySelector('button[type="submit"]');
    
    // Clear previous errors
    errorDiv.classList.remove('show');
    errorDiv.textContent = '';
    
    // Show loading state
    const originalText = submitBtn.innerHTML;
    submitBtn.disabled = true;
    submitBtn.innerHTML = '<span class="loading"></span> Signing in...';
    
    try {
        const response = await fetch(`${API_BASE}/auth/login`, {
            method: 'POST',
            mode: 'cors',
            credentials: 'include',
            headers: { 
                'Content-Type': 'application/json',
                'Accept': 'application/json'
            },
            body: JSON.stringify({ username, password })
        });
        
        if (!response.ok) {
            let errorMessage = `HTTP ${response.status}: ${response.statusText}`;
            try {
                const errorData = await response.json();
                errorMessage = errorData.message || errorData.error || errorMessage;
            } catch (e) {
                const text = await response.text();
                if (text) errorMessage = text;
            }
            throw new Error(errorMessage);
        }
        
        const data = await response.json();
        
        if (data.token) {
            authToken = data.token;
            currentUser = data;
            localStorage.setItem('authToken', authToken);
            localStorage.setItem('currentUser', JSON.stringify(currentUser));
            showApp();
            loadDashboard();
        } else {
            throw new Error('No token received from server');
        }
    } catch (error) {
        console.error('Login error:', error);
        let errorMessage = error.message || 'Connection error. Please check if server is running on http://localhost:8081';
        
        // Provide more helpful error messages
        if (error.message.includes('Failed to fetch') || error.message.includes('NetworkError')) {
            errorMessage = 'Cannot connect to server. Please ensure the backend is running on http://localhost:8081';
        } else if (error.message.includes('401') || error.message.includes('Unauthorized')) {
            errorMessage = 'Invalid username or password. Please check your credentials.';
        } else if (error.message.includes('403')) {
            errorMessage = 'Access forbidden. Please check your credentials.';
        }
        
        errorDiv.textContent = errorMessage;
        errorDiv.classList.add('show');
    } finally {
        submitBtn.disabled = false;
        submitBtn.innerHTML = originalText;
    }
}

function handleLogout() {
    authToken = null;
    currentUser = {};
    localStorage.removeItem('authToken');
    localStorage.removeItem('currentUser');
    showLogin();
}

function showLogin() {
    document.getElementById('loginPage').classList.add('active');
    document.getElementById('appPage').classList.remove('active');
}

function showApp() {
    document.getElementById('loginPage').classList.remove('active');
    document.getElementById('appPage').classList.add('active');
    document.getElementById('currentUser').textContent = currentUser.username || 'User';
}

// Navigation
function navigateToPage(page) {
    document.querySelectorAll('.content-page').forEach(p => p.classList.remove('active'));
    document.querySelectorAll('.nav-item').forEach(n => n.classList.remove('active'));
    
    const pageElement = document.getElementById(`${page}Page`);
    const navElement = document.querySelector(`[data-page="${page}"]`);
    
    if (pageElement) {
        pageElement.classList.add('active');
    }
    if (navElement) {
        navElement.classList.add('active');
    }
    
    const pageTitleElement = document.getElementById('pageTitle');
    if (pageTitleElement) {
        pageTitleElement.textContent = page.charAt(0).toUpperCase() + page.slice(1);
    }
    
    // Load page data - always refresh when navigating
    console.log(`🔄 Navigating to ${page} page, loading data...`);
    
    // Small delay to ensure DOM is ready
    setTimeout(() => {
        switch(page) {
            case 'dashboard':
                loadDashboard();
                break;
            case 'vendors':
                console.log('   📋 Loading vendors on page navigation...');
                loadVendors();
                break;
            case 'vehicles':
                loadVehicles();
                break;
            case 'drivers':
                loadDrivers();
                break;
            case 'documents':
                loadDocuments();
                break;
            case 'delegations':
                loadDelegations();
                break;
        }
    }, 100);
}

// API Helper
async function apiCall(endpoint, options = {}) {
    const headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
        'Expires': '0',
        ...options.headers
    };
    
    if (authToken) {
        headers['Authorization'] = `Bearer ${authToken}`;
    }
    
    // Add cache-busting timestamp for GET requests
    let finalEndpoint = endpoint;
    if (options.method === undefined || options.method === 'GET') {
        if (!endpoint.includes('_t=') && !endpoint.includes('?')) {
            finalEndpoint = `${endpoint}?_t=${Date.now()}`;
        } else if (!endpoint.includes('_t=') && endpoint.includes('?')) {
            finalEndpoint = `${endpoint}&_t=${Date.now()}`;
        }
    }
    
    try {
        const response = await fetch(`${API_BASE}${finalEndpoint}`, {
            ...options,
            headers,
            mode: 'cors',
            credentials: 'include',
            cache: 'no-store'
        });
        
        if (response.status === 401) {
            handleLogout();
            throw new Error('Unauthorized');
        }
        
        // Get response as text first to check if it's valid JSON
        const text = await response.text();
        
        if (!response.ok) {
            let errorMessage = `HTTP ${response.status}: ${response.statusText}`;
            try {
                const errorData = JSON.parse(text);
                errorMessage = errorData.message || errorData.error || errorMessage;
            } catch (e) {
                // If not JSON, use the text or status
                if (text && text.length < 200) {
                    errorMessage = text;
                }
            }
            throw new Error(errorMessage);
        }
        
        // Handle empty responses
        if (!text || text.trim() === '') {
            return {};
        }
        
        // Try to parse JSON
        try {
            return JSON.parse(text);
        } catch (parseError) {
            console.error('JSON Parse Error:', parseError);
            console.error('Response length:', text.length);
            console.error('Response text (first 1000 chars):', text.substring(0, 1000));
            console.error('Response text (last 500 chars):', text.substring(Math.max(0, text.length - 500)));
            
            // Check if response is too large
            if (text.length > 1000000) { // 1MB
                throw new Error(`Response too large (${(text.length / 1024 / 1024).toFixed(2)}MB). This may be due to circular references in the data. Please contact support.`);
            }
            
            // Check if it's a malformed JSON
            if (text.includes('"parentVendor"') && text.includes('"childVendors"')) {
                throw new Error(`Invalid JSON response: Circular reference detected in vendor hierarchy. The vendor was saved successfully, but the response could not be parsed. Please refresh the page to see the new vendor.`);
            }
            
            throw new Error(`Invalid JSON response from server. Response may be too large or malformed. Error: ${parseError.message}`);
        }
    } catch (error) {
        if (error.message.includes('JSON')) {
            throw error;
        }
        throw new Error(`Network error: ${error.message}`);
    }
}

// Dashboard
async function loadDashboard() {
    try {
        const summary = await apiCall(`/dashboard/summary?vendorId=${currentUser.vendorId || 1}`);
        
        document.getElementById('totalVendors').textContent = summary.totalVendors || 0;
        document.getElementById('totalVehicles').textContent = summary.totalVehicles || 0;
        document.getElementById('totalDrivers').textContent = summary.totalDrivers || 0;
        document.getElementById('nonCompliant').textContent = 
            (summary.nonCompliantVehicles || 0) + (summary.nonCompliantDrivers || 0);
        
        // Load non-compliant items
        const vehicles = await apiCall(`/dashboard/non-compliant/vehicles?vendorId=${currentUser.vendorId || 1}`);
        const drivers = await apiCall(`/dashboard/non-compliant/drivers?vendorId=${currentUser.vendorId || 1}`);
        
        displayNonCompliantVehicles(vehicles);
        displayNonCompliantDrivers(drivers);
    } catch (error) {
        console.error('Error loading dashboard:', error);
    }
}

function displayNonCompliantVehicles(vehicles) {
    const container = document.getElementById('nonCompliantVehicles');
    if (vehicles.length === 0) {
        container.innerHTML = '<p style="color: var(--text-light); padding: 20px; text-align: center;">No non-compliant vehicles</p>';
        return;
    }
    
    container.innerHTML = vehicles.map(v => `
        <div class="list-item">
            <div>
                <strong>${v.registrationNumber}</strong> - ${v.model}
            </div>
            <span class="badge badge-danger">Non-Compliant</span>
        </div>
    `).join('');
}

function displayNonCompliantDrivers(drivers) {
    const container = document.getElementById('nonCompliantDrivers');
    if (drivers.length === 0) {
        container.innerHTML = '<p style="color: var(--text-light); padding: 20px; text-align: center;">No non-compliant drivers</p>';
        return;
    }
    
    container.innerHTML = drivers.map(d => `
        <div class="list-item">
            <div>
                <strong>${d.name}</strong> - ${d.licenseNumber}
            </div>
            <span class="badge badge-danger">Non-Compliant</span>
        </div>
    `).join('');
}

// Vendors
async function loadVendors() {
    try {
        console.log('🔄 Loading vendors...');
        let vendors = [];
        
        // Try simple endpoint first - this should return ALL vendors
        try {
            console.log('   Trying /vendors endpoint (should return ALL vendors)...');
            const response = await apiCall('/vendors');
            console.log('   Response received, type:', typeof response, 'isArray:', Array.isArray(response));
            
            if (Array.isArray(response)) {
                vendors = response;
                console.log(`   ✅ Got ${vendors.length} vendors from /vendors endpoint`);
                console.log('   Vendor IDs:', vendors.map(v => v.id).join(', '));
            } else if (response && typeof response === 'object') {
                // Sometimes API might return object with data property
                if (Array.isArray(response.data)) {
                    vendors = response.data;
                    console.log(`   ✅ Got ${vendors.length} vendors from response.data`);
                } else {
                    console.warn('   ⚠️ Response is not an array:', response);
                    vendors = [];
                }
            } else {
                console.warn('   ⚠️ Invalid response format:', typeof response);
                vendors = [];
            }
        } catch (error) {
            console.warn('   ❌ /vendors endpoint failed:', error.message);
            console.warn('   Trying to load ALL vendors individually...');
            
            // Fallback: try to get ALL vendors by trying many IDs
            // This ensures we get ALL vendors, not just hierarchy
            try {
                const vendorPromises = [];
                // Try up to 100 vendor IDs to ensure we get all
                for (let i = 1; i <= 100; i++) {
                    vendorPromises.push(
                        apiCall(`/vendors/${i}`).catch(() => null)
                    );
                }
                const vendorResults = await Promise.all(vendorPromises);
                vendors = vendorResults.filter(v => v !== null && v !== undefined);
                console.log(`   ✅ Got ${vendors.length} vendors from individual calls`);
                console.log('   Vendor IDs:', vendors.map(v => v.id).join(', '));
            } catch (error2) {
                console.error('   ❌ Individual vendor calls also failed:', error2.message);
                vendors = [];
            }
        }
        
        // Remove duplicates by ID (in case hierarchy returned duplicates)
        const uniqueVendors = vendors.filter((v, index, self) => 
            index === self.findIndex(v2 => v2.id === v.id)
        );
        
        if (uniqueVendors.length !== vendors.length) {
            console.log(`   🔄 Removed ${vendors.length - uniqueVendors.length} duplicate vendors`);
        }
        
        vendors = uniqueVendors;
        
        console.log(`📊 Total unique vendors to display: ${vendors.length}`);
        if (vendors.length > 0) {
            console.log('   First vendor:', vendors[0].name, '(ID:', vendors[0].id + ')');
            console.log('   Last vendor:', vendors[vendors.length - 1].name, '(ID:', vendors[vendors.length - 1].id + ')');
            console.log('   All vendor IDs:', vendors.map(v => v.id).join(', '));
        } else {
            console.warn('   ⚠️ No vendors found!');
        }
        
        displayVendors(vendors);
    } catch (error) {
        console.error('❌ Error loading vendors:', error);
        console.error('   Error details:', error.stack);
        showErrorMessage('Error loading vendors: ' + error.message);
        // Still try to display empty state
        displayVendors([]);
    }
}

function displayVendors(vendors) {
    console.log('🎨 displayVendors called with:', vendors?.length || 0, 'vendors');
    
    const tbody = document.getElementById('vendorsTableBody');
    if (!tbody) {
        console.error('❌ vendorsTableBody element not found!');
        console.error('   Available elements:', document.querySelectorAll('[id*="vendor"]'));
        // Try to find the page element
        const vendorsPage = document.getElementById('vendorsPage');
        if (vendorsPage) {
            console.log('   vendorsPage found, checking for table...');
            const table = vendorsPage.querySelector('table tbody');
            if (table) {
                console.log('   Found table tbody, using it');
                table.innerHTML = '<tr><td colspan="6" style="text-align: center; padding: 40px; color: var(--text-light);">Error: vendorsTableBody not found</td></tr>';
            }
        }
        return;
    }
    
    if (!Array.isArray(vendors)) {
        console.error('❌ vendors is not an array:', typeof vendors, vendors);
        vendors = [];
    }
    
    console.log(`📋 Displaying ${vendors.length} vendors in table`);
    
    if (vendors.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" style="text-align: center; padding: 40px; color: var(--text-light);">No vendors found. Click "Add Vendor" to create one.</td></tr>';
        console.log('   ✅ Empty state displayed');
        return;
    }
    
    try {
        const rows = vendors.map((v, index) => {
            if (!v || !v.id) {
                console.warn(`   ⚠️ Invalid vendor at index ${index}:`, v);
                return null;
            }
            
            const parentName = v.parentVendor ? 
                (typeof v.parentVendor === 'object' ? (v.parentVendor.name || '-') : v.parentVendor) : '-';
            const vendorName = v.name || 'Unnamed';
            const vendorType = v.type || 'UNKNOWN';
            const isActive = v.active !== false;
            
            return `
            <tr>
                <td>${v.id}</td>
                <td><strong>${vendorName}</strong></td>
                <td><span class="badge badge-info">${vendorType}</span></td>
                <td>${parentName}</td>
                <td>${isActive ? '<span class="badge badge-success">Active</span>' : '<span class="badge badge-danger">Inactive</span>'}</td>
                <td class="action-buttons">
                    <button class="btn btn-sm btn-secondary" onclick="viewVendor(${v.id})">
                        <i class="fas fa-eye"></i> View
                    </button>
                    <button class="btn btn-sm btn-primary" onclick="showVendorModal(${v.id})">
                        <i class="fas fa-edit"></i> Edit
                    </button>
                </td>
            </tr>
        `;
        }).filter(row => row !== null);
        
        tbody.innerHTML = rows.join('');
        console.log(`   ✅ Vendors table updated with ${rows.length} rows`);
        
        // Verify the update
        const rowCount = tbody.querySelectorAll('tr').length;
        console.log(`   ✅ Verified: ${rowCount} rows in table`);
        
        // Log all vendor IDs that are displayed
        const displayedIds = vendors.map(v => v.id).join(', ');
        console.log(`   📋 Displayed vendor IDs: ${displayedIds}`);
    } catch (error) {
        console.error('❌ Error rendering vendors:', error);
        tbody.innerHTML = '<tr><td colspan="6" style="text-align: center; padding: 40px; color: var(--red);">Error displaying vendors: ' + error.message + '</td></tr>';
    }
}

// Vehicles
async function loadVehicles() {
    try {
        console.log('🔄 ========== LOADING VEHICLES ==========');
        console.log('   Timestamp:', new Date().toISOString());
        let vehicles = [];
        
        // Try to get ALL vehicles directly first (new endpoint)
        try {
            console.log('   Step 1: Trying /vehicles endpoint (all vehicles)...');
            const allVehiclesResponse = await apiCall('/vehicles');
            if (Array.isArray(allVehiclesResponse)) {
                vehicles = allVehiclesResponse;
                console.log(`   ✅ Got ${vehicles.length} vehicles from /vehicles endpoint`);
                if (vehicles.length > 0) {
                    console.log('   Vehicle IDs:', vehicles.map(v => v.id).join(', '));
                    console.log('   Registrations:', vehicles.map(v => v.registrationNumber).join(', '));
                }
            } else {
                console.warn('   ⚠️ /vehicles endpoint response is not an array, trying vendor-by-vendor...');
                throw new Error('Not an array');
            }
        } catch (error) {
            console.warn('   ⚠️ /vehicles endpoint failed, trying vendor-by-vendor approach:', error.message);
            
            // Fallback: Get vehicles from all vendors
            try {
                console.log('   Step 2: Getting all vendors...');
                const allVendors = await apiCall('/vendors');
                if (Array.isArray(allVendors) && allVendors.length > 0) {
                    console.log(`   ✅ Found ${allVendors.length} vendors`);
                    console.log(`   Step 3: Loading vehicles from each vendor...`);
                    const allVehicles = [];
                    
                    // Load vehicles from all vendors sequentially
                    const timestamp = Date.now();
                    for (const vendor of allVendors) {
                        try {
                            const vendorVehicles = await apiCall(`/vehicles/vendor/${vendor.id}?_t=${timestamp}`);
                            if (Array.isArray(vendorVehicles)) {
                                console.log(`   ✅ Vendor ${vendor.id} (${vendor.name}): ${vendorVehicles.length} vehicles`);
                                if (vendorVehicles.length > 0) {
                                    console.log(`      IDs: ${vendorVehicles.map(v => v.id).join(', ')}`);
                                    console.log(`      Registrations: ${vendorVehicles.map(v => v.registrationNumber).join(', ')}`);
                                }
                                allVehicles.push(...vendorVehicles);
                            } else {
                                console.warn(`   ⚠️ Vendor ${vendor.id}: Response is not an array`);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Vendor ${vendor.id}: Failed - ${e.message}`);
                        }
                    }
                    
                    vehicles = allVehicles;
                    console.log(`   ✅ Total vehicles loaded from all vendors: ${vehicles.length}`);
                } else {
                    console.warn('   ⚠️ No vendors found or invalid response');
                    vehicles = [];
                }
            } catch (error2) {
                console.warn('   ❌ Failed to get all vendors, trying vendor-specific:', error2.message);
                // Last fallback: current user's vendor
                try {
                    const vendorId = currentUser.vendorId || 1;
                    const timestamp = Date.now();
                    vehicles = await apiCall(`/vehicles/vendor/${vendorId}?_t=${timestamp}`);
                    if (!Array.isArray(vehicles)) {
                        vehicles = [];
                    }
                    console.log(`   ✅ Got ${vehicles.length} vehicles from vendor ${vendorId}`);
                } catch (error3) {
                    console.error('   ❌ All methods failed:', error3);
                    vehicles = [];
                }
            }
        }
        
        // Remove duplicates by ID
        const uniqueVehicles = vehicles.filter((v, index, self) => 
            v && v.id && index === self.findIndex(v2 => v2 && v2.id === v.id)
        );
        
        if (uniqueVehicles.length !== vehicles.length) {
            console.log(`   🔄 Removed ${vehicles.length - uniqueVehicles.length} duplicate vehicles`);
        }
        
        console.log(`📊 Total unique vehicles to display: ${uniqueVehicles.length}`);
        if (uniqueVehicles.length > 0) {
            console.log('   First vehicle:', uniqueVehicles[0].registrationNumber, '(ID:', uniqueVehicles[0].id + ')');
            console.log('   Last vehicle:', uniqueVehicles[uniqueVehicles.length - 1].registrationNumber, '(ID:', uniqueVehicles[uniqueVehicles.length - 1].id + ')');
            console.log('   All IDs:', uniqueVehicles.map(v => v.id).join(', '));
        } else {
            console.warn('   ⚠️ NO VEHICLES TO DISPLAY!');
        }
        
        console.log('🔄 ========== DISPLAYING VEHICLES ==========');
        displayVehicles(uniqueVehicles);
    } catch (error) {
        console.error('❌ Error loading vehicles:', error);
        console.error('   Error details:', error.stack);
        showErrorMessage('Error loading vehicles: ' + error.message);
        displayVehicles([]);
    }
}

function displayVehicles(vehicles) {
    const tbody = document.getElementById('vehiclesTableBody');
    if (!tbody) {
        console.error('vehiclesTableBody element not found!');
        return;
    }
    
    if (!Array.isArray(vehicles)) {
        console.error('Vehicles is not an array:', vehicles);
        vehicles = [];
    }
    
    console.log(`🎨 Displaying ${vehicles.length} vehicles in table`);
    
    if (vehicles.length === 0) {
        tbody.innerHTML = '<tr><td colspan="8" style="text-align: center; padding: 40px; color: var(--text-light);">No vehicles found. Click "Add Vehicle" to create one.</td></tr>';
        console.log('   ✅ Empty state displayed');
        return;
    }
    
    tbody.innerHTML = vehicles.map(v => {
        const status = v.status || 'INACTIVE';
        const statusClass = status === 'ACTIVE' ? 'badge-success' : 'badge-danger';
        const compliant = v.compliant !== false;
        
        return `
        <tr>
            <td>${v.id || 'N/A'}</td>
            <td><strong>${v.registrationNumber || 'N/A'}</strong></td>
            <td>${v.model || 'N/A'}</td>
            <td>${v.seatingCapacity || 'N/A'}</td>
            <td>${v.fuelType || 'N/A'}</td>
            <td><span class="badge ${statusClass}">${status}</span></td>
            <td>${compliant ? '<span class="badge badge-success">Yes</span>' : '<span class="badge badge-danger">No</span>'}</td>
            <td class="action-buttons">
                <button class="btn btn-sm btn-secondary" onclick="viewVehicle(${v.id})">
                    <i class="fas fa-eye"></i> View
                </button>
                <button class="btn btn-sm btn-primary" onclick="showVehicleModal(${v.id})">
                    <i class="fas fa-edit"></i> Edit
                </button>
            </td>
        </tr>
    `;
    }).join('');
    
    console.log(`   ✅ Vehicles table updated with ${vehicles.length} vehicles`);
    
    // Verify the update
    const rowCount = tbody.querySelectorAll('tr').length;
    console.log(`   ✅ Verified: ${rowCount} rows in table`);
    
    // Log all vehicle IDs that are displayed
    if (vehicles.length > 0) {
        const displayedIds = vehicles.map(v => v.id).join(', ');
        const displayedRegs = vehicles.map(v => v.registrationNumber).join(', ');
        console.log(`   📋 Displayed vehicle IDs: ${displayedIds}`);
        console.log(`   📋 Displayed registrations: ${displayedRegs}`);
    }
    
    // Final verification
    const finalRowCount = tbody.querySelectorAll('tr').length;
    console.log(`   ✅ Final verification: ${finalRowCount} rows displayed in table`);
}

// Drivers
async function loadDrivers() {
    try {
        console.log('🔄 ========== LOADING DRIVERS ==========');
        console.log('   Timestamp:', new Date().toISOString());
        let drivers = [];
        
        // Try to get ALL drivers directly first (new endpoint)
        try {
            console.log('   Step 1: Trying /drivers endpoint (all drivers)...');
            const allDriversResponse = await apiCall('/drivers');
            if (Array.isArray(allDriversResponse)) {
                drivers = allDriversResponse;
                console.log(`   ✅ Got ${drivers.length} drivers from /drivers endpoint`);
                if (drivers.length > 0) {
                    console.log('   Driver IDs:', drivers.map(d => d.id).join(', '));
                    console.log('   Driver Names:', drivers.map(d => d.name).join(', '));
                }
            } else {
                console.warn('   ⚠️ /drivers endpoint response is not an array, trying vendor-by-vendor...');
                throw new Error('Not an array');
            }
        } catch (error) {
            console.warn('   ⚠️ /drivers endpoint failed, trying vendor-by-vendor approach:', error.message);
            
            // Fallback: Get drivers from all vendors
            try {
                console.log('   Step 2: Getting all vendors...');
                const allVendors = await apiCall('/vendors');
                if (Array.isArray(allVendors) && allVendors.length > 0) {
                    console.log(`   ✅ Found ${allVendors.length} vendors`);
                    console.log(`   Step 3: Loading drivers from each vendor...`);
                    const allDrivers = [];
                    
                    // Load drivers from all vendors sequentially
                    const timestamp = Date.now();
                    for (const vendor of allVendors) {
                        try {
                            const vendorDrivers = await apiCall(`/drivers/vendor/${vendor.id}?_t=${timestamp}`);
                            if (Array.isArray(vendorDrivers)) {
                                console.log(`   ✅ Vendor ${vendor.id} (${vendor.name}): ${vendorDrivers.length} drivers`);
                                if (vendorDrivers.length > 0) {
                                    console.log(`      IDs: ${vendorDrivers.map(d => d.id).join(', ')}`);
                                    console.log(`      Names: ${vendorDrivers.map(d => d.name).join(', ')}`);
                                }
                                allDrivers.push(...vendorDrivers);
                            } else {
                                console.warn(`   ⚠️ Vendor ${vendor.id}: Response is not an array`);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Vendor ${vendor.id}: Failed - ${e.message}`);
                        }
                    }
                    
                    drivers = allDrivers;
                    console.log(`   ✅ Total drivers loaded from all vendors: ${drivers.length}`);
                } else {
                    console.warn('   ⚠️ No vendors found or invalid response');
                    drivers = [];
                }
            } catch (error2) {
                console.warn('   ❌ Failed to get all vendors, trying vendor-specific:', error2.message);
                // Last fallback: current user's vendor
                try {
                    const vendorId = currentUser.vendorId || 1;
                    const timestamp = Date.now();
                    drivers = await apiCall(`/drivers/vendor/${vendorId}?_t=${timestamp}`);
                    if (!Array.isArray(drivers)) {
                        drivers = [];
                    }
                    console.log(`   ✅ Got ${drivers.length} drivers from vendor ${vendorId}`);
                } catch (error3) {
                    console.error('   ❌ All methods failed:', error3);
                    drivers = [];
                }
            }
        }
        
        // Remove duplicates by ID
        const uniqueDrivers = drivers.filter((d, index, self) => 
            d && d.id && index === self.findIndex(d2 => d2 && d2.id === d.id)
        );
        
        if (uniqueDrivers.length !== drivers.length) {
            console.log(`   🔄 Removed ${drivers.length - uniqueDrivers.length} duplicate drivers`);
        }
        
        console.log(`📊 Total unique drivers to display: ${uniqueDrivers.length}`);
        if (uniqueDrivers.length > 0) {
            console.log('   First driver:', uniqueDrivers[0].name, '(ID:', uniqueDrivers[0].id + ')');
            console.log('   Last driver:', uniqueDrivers[uniqueDrivers.length - 1].name, '(ID:', uniqueDrivers[uniqueDrivers.length - 1].id + ')');
            console.log('   All IDs:', uniqueDrivers.map(d => d.id).join(', '));
        } else {
            console.warn('   ⚠️ NO DRIVERS TO DISPLAY!');
        }
        
        console.log('🔄 ========== DISPLAYING DRIVERS ==========');
        displayDrivers(uniqueDrivers);
    } catch (error) {
        console.error('❌ Error loading drivers:', error);
        console.error('   Error details:', error.stack);
        showErrorMessage('Error loading drivers: ' + error.message);
        displayDrivers([]);
    }
}

function displayDrivers(drivers) {
    const tbody = document.getElementById('driversTableBody');
    if (!tbody) {
        console.error('driversTableBody element not found!');
        return;
    }
    
    if (!Array.isArray(drivers)) {
        console.error('Drivers is not an array:', drivers);
        drivers = [];
    }
    
    console.log('Displaying drivers in table:', drivers.length);
    
    if (drivers.length === 0) {
        tbody.innerHTML = '<tr><td colspan="8" style="text-align: center; padding: 40px; color: var(--text-light);">No drivers found</td></tr>';
        return;
    }
    
    // Update colspan if we added a new button
    const actionButtonsCount = 3; // View, Edit, Assign Vehicle
    
    tbody.innerHTML = drivers.map(d => {
        const status = d.status || 'UNAVAILABLE';
        const statusClass = status === 'AVAILABLE' ? 'badge-success' : 'badge-danger';
        const compliant = d.compliant !== false;
        const vehicleReg = d.vehicle ? (typeof d.vehicle === 'object' ? d.vehicle.registrationNumber : d.vehicle) : 'Unassigned';
        
        return `
        <tr>
            <td>${d.id || 'N/A'}</td>
            <td><strong>${d.name || 'N/A'}</strong></td>
            <td>${d.licenseNumber || 'N/A'}</td>
            <td>${d.contactNumber || 'N/A'}</td>
            <td>${vehicleReg}</td>
            <td><span class="badge ${statusClass}">${status}</span></td>
            <td>${compliant ? '<span class="badge badge-success">Yes</span>' : '<span class="badge badge-danger">No</span>'}</td>
            <td class="action-buttons">
                <button class="btn btn-sm btn-secondary" onclick="viewDriver(${d.id})">
                    <i class="fas fa-eye"></i> View
                </button>
                <button class="btn btn-sm btn-primary" onclick="showDriverModal(${d.id})">
                    <i class="fas fa-edit"></i> Edit
                </button>
                <button class="btn btn-sm btn-info" onclick="showAssignVehicleModal(${d.id})" title="Assign to Vehicle">
                    <i class="fas fa-car"></i> Assign Vehicle
                </button>
            </td>
        </tr>
    `;
    }).join('');
    
    console.log(`   ✅ Drivers table updated with ${drivers.length} drivers`);
    
    // Verify the update
    const rowCount = tbody.querySelectorAll('tr').length;
    console.log(`   ✅ Verified: ${rowCount} rows in table`);
    
    // Log all driver IDs that are displayed
    if (drivers.length > 0) {
        const displayedIds = drivers.map(d => d.id).join(', ');
        const displayedNames = drivers.map(d => d.name).join(', ');
        console.log(`   📋 Displayed driver IDs: ${displayedIds}`);
        console.log(`   📋 Displayed driver names: ${displayedNames}`);
    }
    
    // Final verification
    const finalRowCount = tbody.querySelectorAll('tr').length;
    console.log(`   ✅ Final verification: ${finalRowCount} rows displayed in table`);
}

// Documents
async function loadDocuments() {
    try {
        console.log('Loading documents...');
        let allDocuments = [];
        
        // Try to get all documents by loading from all drivers and vehicles
        try {
            // First, try to get all vendors
            const vendors = await apiCall('/vendors');
            if (Array.isArray(vendors)) {
                // Get all drivers and vehicles from all vendors
                for (const vendor of vendors) {
                    try {
                        // Get drivers for this vendor
                        const drivers = await apiCall(`/drivers/vendor/${vendor.id}`);
                        if (Array.isArray(drivers)) {
                            for (const driver of drivers) {
                                try {
                                    const driverDocs = await apiCall(`/documents/driver/${driver.id}`);
                                    if (Array.isArray(driverDocs)) {
                                        allDocuments.push(...driverDocs);
                                    }
                                } catch (e) {
                                    console.warn(`Failed to load documents for driver ${driver.id}`);
                                }
                            }
                        }
                        
                        // Get vehicles for this vendor
                        const vehicles = await apiCall(`/vehicles/vendor/${vendor.id}`);
                        if (Array.isArray(vehicles)) {
                            for (const vehicle of vehicles) {
                                try {
                                    const vehicleDocs = await apiCall(`/documents/vehicle/${vehicle.id}`);
                                    if (Array.isArray(vehicleDocs)) {
                                        allDocuments.push(...vehicleDocs);
                                    }
                                } catch (e) {
                                    console.warn(`Failed to load documents for vehicle ${vehicle.id}`);
                                }
                            }
                        }
                    } catch (e) {
                        console.warn(`Failed to load data for vendor ${vendor.id}`);
                    }
                }
            }
        } catch (error) {
            console.warn('Failed to load all documents, trying pending only:', error);
            // Fallback to pending documents
            try {
                const pending = await apiCall('/documents/pending');
                if (Array.isArray(pending)) {
                    allDocuments = pending;
                }
            } catch (e) {
                console.error('Failed to load pending documents:', e);
            }
        }
        
        // Remove duplicates based on ID
        const uniqueDocuments = allDocuments.filter((doc, index, self) => 
            index === self.findIndex(d => d.id === doc.id)
        );
        
        console.log(`Displaying ${uniqueDocuments.length} documents`);
        displayDocuments(uniqueDocuments);
    } catch (error) {
        console.error('Error loading documents:', error);
        showErrorMessage('Error loading documents: ' + error.message);
        displayDocuments([]);
    }
}

function displayDocuments(documents) {
    const tbody = document.getElementById('documentsTableBody');
    if (!tbody) {
        console.error('documentsTableBody element not found!');
        return;
    }
    
    if (!Array.isArray(documents)) {
        console.error('Documents is not an array:', documents);
        documents = [];
    }
    
    console.log('Displaying documents in table:', documents.length);
    
    if (documents.length === 0) {
        tbody.innerHTML = '<tr><td colspan="7" style="text-align: center; padding: 40px; color: var(--text-light);">No documents found</td></tr>';
        return;
    }
    
    tbody.innerHTML = documents.map(d => {
        const expiryDate = d.expiryDate ? new Date(d.expiryDate).toLocaleDateString() : 'N/A';
        const status = d.status || 'PENDING';
        const statusClass = status === 'APPROVED' ? 'badge-success' : status === 'PENDING' ? 'badge-warning' : 'badge-danger';
        const associatedWith = d.driver ? `Driver: ${d.driver.name || d.driver.id || 'N/A'}` : 
                                d.vehicle ? `Vehicle: ${d.vehicle.registrationNumber || d.vehicle.id || 'N/A'}` : '-';
        
        return `
        <tr>
            <td>${d.id || 'N/A'}</td>
            <td>${d.type || 'N/A'}</td>
            <td>${d.fileName || 'N/A'}</td>
            <td>${expiryDate}</td>
            <td><span class="badge ${statusClass}">${status}</span></td>
            <td>${associatedWith}</td>
            <td class="action-buttons">
                ${status !== 'APPROVED' ? `<button class="btn btn-sm btn-success" onclick="approveDocument(${d.id})">
                    <i class="fas fa-check"></i> Approve
                </button>` : ''}
                <button class="btn btn-sm btn-primary" onclick="showDocumentModal(${d.id})">
                    <i class="fas fa-edit"></i> Edit
                </button>
            </td>
        </tr>
    `;
    }).join('');
    
    console.log('Documents table updated with', documents.length, 'documents');
}

// Delegations
async function loadDelegations() {
    try {
        console.log('🔄 ========== LOADING DELEGATIONS ==========');
        console.log('   Timestamp:', new Date().toISOString());
        let delegations = [];
        
        // Try to get ALL delegations directly first (new endpoint)
        try {
            console.log('   Step 1: Trying /delegations endpoint (all delegations)...');
            const allDelegationsResponse = await apiCall('/delegations');
            if (Array.isArray(allDelegationsResponse)) {
                delegations = allDelegationsResponse;
                console.log(`   ✅ Got ${delegations.length} delegations from /delegations endpoint`);
                if (delegations.length > 0) {
                    console.log('   Delegation IDs:', delegations.map(d => d.id).join(', '));
                }
            } else {
                console.warn('   ⚠️ /delegations endpoint response is not an array, trying vendor-by-vendor...');
                throw new Error('Not an array');
            }
        } catch (error) {
            console.warn('   ⚠️ /delegations endpoint failed, trying vendor-by-vendor approach:', error.message);
            
            // Fallback: Get delegations from all vendors
            try {
                console.log('   Step 2: Getting all vendors...');
                const allVendors = await apiCall('/vendors');
                if (Array.isArray(allVendors) && allVendors.length > 0) {
                    console.log(`   ✅ Found ${allVendors.length} vendors`);
                    console.log(`   Step 3: Loading delegations from each vendor...`);
                    const allDelegations = [];
                    
                    // Load delegations from all vendors sequentially
                    const timestamp = Date.now();
                    for (const vendor of allVendors) {
                        // Get delegations where this vendor is super vendor
                        try {
                            const superDelegations = await apiCall(`/delegations/super-vendor/${vendor.id}?_t=${timestamp}`);
                            if (Array.isArray(superDelegations)) {
                                console.log(`   ✅ Super Vendor ${vendor.id} (${vendor.name}): ${superDelegations.length} delegations`);
                                allDelegations.push(...superDelegations);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Super Vendor ${vendor.id}: Failed - ${e.message}`);
                        }
                        
                        // Get delegations where this vendor is delegated vendor
                        try {
                            const delegatedDelegations = await apiCall(`/delegations/delegated-vendor/${vendor.id}?_t=${timestamp}`);
                            if (Array.isArray(delegatedDelegations)) {
                                console.log(`   ✅ Delegated Vendor ${vendor.id} (${vendor.name}): ${delegatedDelegations.length} delegations`);
                                allDelegations.push(...delegatedDelegations);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Delegated Vendor ${vendor.id}: Failed - ${e.message}`);
                        }
                    }
                    
                    delegations = allDelegations;
                    console.log(`   ✅ Total delegations loaded from all vendors: ${delegations.length}`);
                } else {
                    console.warn('   ⚠️ No vendors found or invalid response');
                    delegations = [];
                }
            } catch (error2) {
                console.warn('   ❌ Failed to get all vendors, trying vendor-specific:', error2.message);
                // Last fallback: current user's vendor
                try {
                    const vendorId = currentUser.vendorId || 1;
                    const timestamp = Date.now();
                    delegations = await apiCall(`/delegations/super-vendor/${vendorId}?_t=${timestamp}`);
                    if (!Array.isArray(delegations)) {
                        delegations = [];
                    }
                    console.log(`   ✅ Got ${delegations.length} delegations from vendor ${vendorId}`);
                } catch (error3) {
                    console.error('   ❌ All methods failed:', error3);
                    delegations = [];
                }
            }
        }
        
        // Remove duplicates by ID
        const uniqueDelegations = delegations.filter((d, index, self) => 
            d && d.id && index === self.findIndex(d2 => d2 && d2.id === d.id)
        );
        
        if (uniqueDelegations.length !== delegations.length) {
            console.log(`   🔄 Removed ${delegations.length - uniqueDelegations.length} duplicate delegations`);
        }
        
        console.log(`📊 Total unique delegations to display: ${uniqueDelegations.length}`);
        if (uniqueDelegations.length > 0) {
            console.log('   All IDs:', uniqueDelegations.map(d => d.id).join(', '));
        } else {
            console.warn('   ⚠️ NO DELEGATIONS TO DISPLAY!');
        }
        
        console.log('🔄 ========== DISPLAYING DELEGATIONS ==========');
        displayDelegations(uniqueDelegations);
    } catch (error) {
        console.error('❌ Error loading delegations:', error);
        console.error('   Error details:', error.stack);
        showErrorMessage('Error loading delegations: ' + error.message);
        displayDelegations([]);
    }
}

function displayDelegations(delegations) {
    const tbody = document.getElementById('delegationsTableBody');
    if (!tbody) {
        console.error('delegationsTableBody element not found!');
        return;
    }
    
    if (!Array.isArray(delegations)) {
        console.error('Delegations is not an array:', delegations);
        delegations = [];
    }
    
    console.log('Displaying delegations in table:', delegations.length);
    
    if (delegations.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" style="text-align: center; padding: 40px; color: var(--text-light);">No delegations found</td></tr>';
        return;
    }
    
    tbody.innerHTML = delegations.map(d => {
        const superVendorName = d.superVendor ? (typeof d.superVendor === 'object' ? d.superVendor.name : d.superVendor) : '-';
        const delegatedVendorName = d.delegatedVendor ? (typeof d.delegatedVendor === 'object' ? d.delegatedVendor.name : d.delegatedVendor) : '-';
        const scopes = Array.isArray(d.scopes) ? d.scopes.join(', ') : (d.scopes || 'N/A');
        const isActive = d.active !== false;
        
        return `
        <tr>
            <td>${d.id || 'N/A'}</td>
            <td>${superVendorName}</td>
            <td>${delegatedVendorName}</td>
            <td>${scopes}</td>
            <td>${isActive ? '<span class="badge badge-success">Active</span>' : '<span class="badge badge-danger">Inactive</span>'}</td>
            <td class="action-buttons">
                ${isActive ? `<button class="btn btn-sm btn-danger" onclick="revokeDelegation(${d.id})">
                    <i class="fas fa-times"></i> Revoke
                </button>` : ''}
                <button class="btn btn-sm btn-primary" onclick="showDelegationModal(${d.id})">
                    <i class="fas fa-edit"></i> Edit
                </button>
            </td>
        </tr>
    `;
    }).join('');
    
    console.log(`   ✅ Delegations table updated with ${delegations.length} delegations`);
    
    // Verify the update
    const rowCount = tbody.querySelectorAll('tr').length;
    console.log(`   ✅ Verified: ${rowCount} rows in table`);
    
    // Log all delegation IDs that are displayed
    if (delegations.length > 0) {
        const displayedIds = delegations.map(d => d.id).join(', ');
        console.log(`   📋 Displayed delegation IDs: ${displayedIds}`);
    }
    
    // Final verification
    const finalRowCount = tbody.querySelectorAll('tr').length;
    console.log(`   ✅ Final verification: ${finalRowCount} rows displayed in table`);
}

// Helper Functions
async function loadVendorOptions(selectId) {
    try {
        const vendors = await apiCall('/vendors/1/hierarchy');
        const select = document.getElementById(selectId);
        select.innerHTML = '<option value="">All Vendors</option>' + 
            vendors.map(v => `<option value="${v.id}">${v.name}</option>`).join('');
    } catch (error) {
        console.error('Error loading vendor options:', error);
    }
}

// Modal Functions
function showModal(title, content) {
    document.getElementById('modalTitle').textContent = title;
    document.getElementById('modalBody').innerHTML = content;
    document.getElementById('modalOverlay').classList.add('active');
}

function closeModal() {
    document.getElementById('modalOverlay').classList.remove('active');
}

// Action Functions
async function approveDocument(id) {
    try {
        console.log('Approving document:', id);
        await apiCall(`/documents/${id}/status?status=APPROVED`, { method: 'PATCH' });
        showSuccessMessage('Document approved successfully!');
        setTimeout(() => {
            console.log('Reloading documents after approval...');
            navigateToPage('documents');
            loadDocuments();
        }, 1000);
    } catch (error) {
        console.error('Error approving document:', error);
        showErrorMessage('Error approving document: ' + error.message);
    }
}

async function revokeDelegation(id) {
    if (!confirm('Are you sure you want to revoke this delegation?')) return;
    
    try {
        console.log('Revoking delegation:', id);
        await apiCall(`/delegations/${id}`, { method: 'DELETE' });
        showSuccessMessage('Delegation revoked successfully!');
        setTimeout(() => {
            console.log('Reloading delegations after revocation...');
            navigateToPage('delegations');
            loadDelegations();
        }, 1000);
    } catch (error) {
        console.error('Error revoking delegation:', error);
        showErrorMessage('Error revoking delegation: ' + error.message);
    }
}

async function viewVendor(id) {
    try {
        const vendor = await apiCall(`/vendors/${id}`);
        const content = `
            <div class="view-details">
                <h3>${vendor.name}</h3>
                <p><strong>Type:</strong> ${vendor.type}</p>
                <p><strong>Parent:</strong> ${vendor.parentVendor ? vendor.parentVendor.name : 'None'}</p>
                <p><strong>Status:</strong> ${vendor.active ? 'Active' : 'Inactive'}</p>
                <p><strong>Address:</strong> ${vendor.address || 'N/A'}</p>
                <p><strong>Contact:</strong> ${vendor.contactNumber || 'N/A'}</p>
                <p><strong>Email:</strong> ${vendor.email || 'N/A'}</p>
                <div class="form-actions" style="margin-top: 20px;">
                    <button class="btn btn-primary" onclick="closeModal(); setTimeout(() => showVendorModal(${id}), 100);">
                        <i class="fas fa-edit"></i> Edit
                    </button>
                    <button class="btn btn-secondary" onclick="closeModal()">Close</button>
                </div>
            </div>
        `;
        showModal('Vendor Details', content);
    } catch (error) {
        showErrorMessage('Error loading vendor: ' + error.message);
    }
}

async function viewVehicle(id) {
    try {
        const vehicle = await apiCall(`/vehicles/${id}`);
        const content = `
            <div class="view-details">
                <h3>${vehicle.registrationNumber}</h3>
                <p><strong>Model:</strong> ${vehicle.model}</p>
                <p><strong>Capacity:</strong> ${vehicle.seatingCapacity} seats</p>
                <p><strong>Fuel Type:</strong> ${vehicle.fuelType}</p>
                <p><strong>Status:</strong> ${vehicle.status}</p>
                <p><strong>Compliant:</strong> ${vehicle.compliant ? 'Yes' : 'No'}</p>
                <p><strong>Vendor:</strong> ${vehicle.vendor ? vehicle.vendor.name : 'N/A'}</p>
                <div class="form-actions" style="margin-top: 20px;">
                    <button class="btn btn-primary" onclick="closeModal(); setTimeout(() => showVehicleModal(${id}), 100);">
                        <i class="fas fa-edit"></i> Edit
                    </button>
                    <button class="btn btn-secondary" onclick="closeModal()">Close</button>
                </div>
            </div>
        `;
        showModal('Vehicle Details', content);
    } catch (error) {
        showErrorMessage('Error loading vehicle: ' + error.message);
    }
}

async function viewDriver(id) {
    try {
        const driver = await apiCall(`/drivers/${id}`);
        const content = `
            <div class="view-details">
                <h3>${driver.name}</h3>
                <p><strong>License:</strong> ${driver.licenseNumber}</p>
                <p><strong>Contact:</strong> ${driver.contactNumber}</p>
                <p><strong>Email:</strong> ${driver.email || 'N/A'}</p>
                <p><strong>Status:</strong> ${driver.status}</p>
                <p><strong>Compliant:</strong> ${driver.compliant ? 'Yes' : 'No'}</p>
                <p><strong>Vehicle:</strong> ${driver.vehicle ? driver.vehicle.registrationNumber : 'Not assigned'}</p>
                <p><strong>Vendor:</strong> ${driver.vendor ? driver.vendor.name : 'N/A'}</p>
                <div class="form-actions" style="margin-top: 20px;">
                    <button class="btn btn-primary" onclick="closeModal(); setTimeout(() => showDriverModal(${id}), 100);">
                        <i class="fas fa-edit"></i> Edit
                    </button>
                    <button class="btn btn-secondary" onclick="closeModal()">Close</button>
                </div>
            </div>
        `;
        showModal('Driver Details', content);
    } catch (error) {
        showErrorMessage('Error loading driver: ' + error.message);
    }
}

// Form Functions
function showVendorModal(vendorId = null) {
    const isEdit = vendorId !== null;
    const title = isEdit ? 'Edit Vendor' : 'Add Vendor';
    
    let parentOptions = '<option value="">None (Super Vendor)</option>';
    
    // Get vendors for parent selection - use simpler endpoint
    Promise.resolve()
        .then(async () => {
            try {
                // Try new simple endpoint first
                const vendors = await apiCall('/vendors');
                return Array.isArray(vendors) ? vendors : [];
            } catch (error) {
                console.warn('All vendors endpoint failed, trying hierarchy:', error);
                try {
                    const vendors = await apiCall('/vendors/1/hierarchy');
                    return Array.isArray(vendors) ? vendors : [];
                } catch (error2) {
                    console.warn('Hierarchy also failed, using fallback:', error2);
                    // Fallback: get individual vendors
                    // Try to get all vendors individually (up to 50)
                    const vendorPromises = [];
                    for (let i = 1; i <= 50; i++) {
                        vendorPromises.push(apiCall(`/vendors/${i}`).catch(() => null));
                    }
                    const vendorResults = await Promise.all(vendorPromises);
                    return vendorResults.filter(v => v !== null && v !== undefined);
                }
            }
        })
        .then(vendors => {
            vendors.forEach(v => {
                if (v.id !== vendorId) {
                    parentOptions += `<option value="${v.id}">${v.name} (${v.type})</option>`;
                }
            });
            
            const form = `
                <form id="vendorForm" onsubmit="saveVendor(event, ${vendorId || 'null'})">
                    <div class="form-group">
                        <label>Vendor Name *</label>
                        <input type="text" id="vendorName" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label>Vendor Type *</label>
                        <select id="vendorType" class="form-control" required>
                            <option value="">Select Type</option>
                            <option value="SUPER">Super Vendor</option>
                            <option value="REGIONAL">Regional Vendor</option>
                            <option value="CITY">City Vendor</option>
                            <option value="LOCAL">Local Vendor</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Parent Vendor</label>
                        <select id="parentVendorId" class="form-control">
                            ${parentOptions}
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Address</label>
                        <textarea id="vendorAddress" class="form-control" rows="3"></textarea>
                    </div>
                    <div class="form-group">
                        <label>Contact Number</label>
                        <input type="text" id="vendorContact" class="form-control">
                    </div>
                    <div class="form-group">
                        <label>Email</label>
                        <input type="email" id="vendorEmail" class="form-control">
                    </div>
                    <div class="form-actions">
                        <button type="submit" class="btn btn-primary">
                            <i class="fas fa-save"></i> ${isEdit ? 'Update' : 'Create'} Vendor
                        </button>
                        <button type="button" class="btn btn-secondary" onclick="closeModal()">Cancel</button>
                    </div>
                </form>
            `;
            showModal(title, form);
            
            if (isEdit) {
                loadVendorForEdit(vendorId);
            }
        })
        .catch(error => {
            showModal(title, `<p>Error loading form: ${error.message}</p>`);
        });
}

function showVehicleModal(vehicleId = null) {
    const isEdit = vehicleId !== null;
    const title = isEdit ? 'Edit Vehicle' : 'Add Vehicle';
    
    let vendorOptions = '<option value="">Select Vendor</option>';
    
    // Get vendors - try simple endpoint first
    Promise.resolve()
        .then(async () => {
            try {
                const vendors = await apiCall('/vendors');
                return Array.isArray(vendors) ? vendors : [];
            } catch (error) {
                console.warn('All vendors endpoint failed, trying hierarchy:', error);
                try {
                    const vendors = await apiCall('/vendors/1/hierarchy');
                    return Array.isArray(vendors) ? vendors : [];
                } catch (error2) {
                    console.warn('Hierarchy also failed, using fallback:', error2);
                    // Try to get all vendors individually (up to 50)
                    const vendorPromises = [];
                    for (let i = 1; i <= 50; i++) {
                        vendorPromises.push(apiCall(`/vendors/${i}`).catch(() => null));
                    }
                    const vendorResults = await Promise.all(vendorPromises);
                    return vendorResults.filter(v => v !== null && v !== undefined);
                }
            }
        })
        .then(vendors => {
            vendors.forEach(v => {
                vendorOptions += `<option value="${v.id}">${v.name} (${v.type})</option>`;
            });
            
            const form = `
                <form id="vehicleForm" onsubmit="saveVehicle(event, ${vehicleId || 'null'})">
                    <div class="form-group">
                        <label>Vendor *</label>
                        <select id="vehicleVendorId" class="form-control" required>
                            ${vendorOptions}
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Registration Number *</label>
                        <input type="text" id="vehicleRegNumber" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label>Model *</label>
                        <input type="text" id="vehicleModel" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label>Seating Capacity *</label>
                        <input type="number" id="vehicleCapacity" class="form-control" min="1" required>
                    </div>
                    <div class="form-group">
                        <label>Fuel Type *</label>
                        <select id="vehicleFuelType" class="form-control" required>
                            <option value="">Select Fuel Type</option>
                            <option value="PETROL">Petrol</option>
                            <option value="DIESEL">Diesel</option>
                            <option value="CNG">CNG</option>
                            <option value="ELECTRIC">Electric</option>
                            <option value="HYBRID">Hybrid</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Status</label>
                        <select id="vehicleStatus" class="form-control">
                            <option value="INACTIVE" ${!isEdit ? 'selected' : ''}>Inactive (Default - Recommended for new vehicles)</option>
                            <option value="ACTIVE">Active (Requires approved documents)</option>
                            <option value="MAINTENANCE">Maintenance</option>
                        </select>
                        <small class="form-text" style="color: #888; font-size: 0.85em; margin-top: 5px;">
                            <i class="fas fa-info-circle"></i> To activate a vehicle, it must have approved Vehicle Registration and Pollution Certificate documents.
                        </small>
                    </div>
                    <div class="form-actions">
                        <button type="submit" class="btn btn-primary">
                            <i class="fas fa-save"></i> ${isEdit ? 'Update' : 'Create'} Vehicle
                        </button>
                        <button type="button" class="btn btn-secondary" onclick="closeModal()">Cancel</button>
                    </div>
                </form>
            `;
            showModal(title, form);
            
            if (isEdit) {
                loadVehicleForEdit(vehicleId);
            }
        })
        .catch(error => {
            showModal(title, `<p>Error loading form: ${error.message}</p>`);
        });
}

function showDriverModal(driverId = null) {
    const isEdit = driverId !== null;
    const title = isEdit ? 'Edit Driver' : 'Add Driver';
    
    let vendorOptions = '<option value="">Select Vendor</option>';
    
    // Get vendors - try simple endpoint first
    Promise.resolve()
        .then(async () => {
            try {
                const vendors = await apiCall('/vendors');
                return Array.isArray(vendors) ? vendors : [];
            } catch (error) {
                console.warn('All vendors endpoint failed, trying hierarchy:', error);
                try {
                    const vendors = await apiCall('/vendors/1/hierarchy');
                    return Array.isArray(vendors) ? vendors : [];
                } catch (error2) {
                    console.warn('Hierarchy also failed, using fallback:', error2);
                    // Try to get all vendors individually (up to 50)
                    const vendorPromises = [];
                    for (let i = 1; i <= 50; i++) {
                        vendorPromises.push(apiCall(`/vendors/${i}`).catch(() => null));
                    }
                    const vendorResults = await Promise.all(vendorPromises);
                    return vendorResults.filter(v => v !== null && v !== undefined);
                }
            }
        })
        .then(vendors => {
            vendors.forEach(v => {
                vendorOptions += `<option value="${v.id}">${v.name} (${v.type})</option>`;
            });
            
            const form = `
                <form id="driverForm" onsubmit="saveDriver(event, ${driverId || 'null'})">
                    <div class="form-group">
                        <label>Vendor *</label>
                        <select id="driverVendorId" class="form-control" required>
                            ${vendorOptions}
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Driver Name *</label>
                        <input type="text" id="driverName" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label>License Number *</label>
                        <input type="text" id="driverLicense" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label>Contact Number *</label>
                        <input type="text" id="driverContact" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label>Email</label>
                        <input type="email" id="driverEmail" class="form-control">
                    </div>
                    <div class="form-group">
                        <label>Status</label>
                        <select id="driverStatus" class="form-control">
                            <option value="UNAVAILABLE" ${!isEdit ? 'selected' : ''}>Unavailable (Default - Recommended for new drivers)</option>
                            <option value="AVAILABLE">Available (Requires approved documents)</option>
                            <option value="ON_RIDE">On Ride</option>
                        </select>
                        <small class="form-text" style="color: #888; font-size: 0.85em; margin-top: 5px;">
                            <i class="fas fa-info-circle"></i> To set a driver as "Available", they must have an approved Driving License document.
                        </small>
                    </div>
                    <div class="form-actions">
                        <button type="submit" class="btn btn-primary">
                            <i class="fas fa-save"></i> ${isEdit ? 'Update' : 'Create'} Driver
                        </button>
                        <button type="button" class="btn btn-secondary" onclick="closeModal()">Cancel</button>
                    </div>
                </form>
            `;
            showModal(title, form);
            
            if (isEdit) {
                loadDriverForEdit(driverId);
            }
        })
        .catch(error => {
            showModal(title, `<p>Error loading form: ${error.message}</p>`);
        });
}

// Show modal to assign driver to vehicle
async function showAssignVehicleModal(driverId) {
    try {
        // Get driver details first
        const driver = await apiCall(`/drivers/${driverId}`);
        
        const title = `Assign Vehicle to ${driver.name}`;
        
        const form = `
            <form id="assignVehicleForm" onsubmit="saveDriverVehicleAssignment(event, ${driverId})">
                <div class="form-group">
                    <label>Current Vehicle</label>
                    <input type="text" class="form-control" value="${driver.vehicle ? driver.vehicle.registrationNumber : 'Unassigned'}" disabled style="background-color: #f5f5f5;">
                </div>
                <div class="form-group">
                    <label>Select Vehicle *</label>
                    <select id="assignVehicleId" class="form-control" required>
                        <option value="">Loading vehicles...</option>
                    </select>
                    <small class="form-text" style="color: #888; font-size: 0.85em; margin-top: 5px;">
                        <i class="fas fa-info-circle"></i> Only vehicles from the same vendor subtree can be assigned. Vehicle must be ACTIVE.
                    </small>
                </div>
                <div class="form-group">
                    <label>Driver Vendor</label>
                    <input type="text" class="form-control" value="${driver.vendor ? driver.vendor.name + ' (' + driver.vendor.type + ')' : 'N/A'}" disabled style="background-color: #f5f5f5;">
                </div>
                <div class="form-actions">
                    <button type="submit" class="btn btn-primary">
                        <i class="fas fa-save"></i> Assign Vehicle
                    </button>
                    <button type="button" class="btn btn-secondary" onclick="closeModal()">Cancel</button>
                </div>
            </form>
        `;
        
        showModal(title, form);
        
        // Load vehicles for this driver's vendor subtree
        await loadVehiclesForAssignment(driverId, driver.vendor?.id);
        
    } catch (error) {
        showErrorMessage('Error loading assignment form: ' + error.message);
    }
}

// Load vehicles that can be assigned to this driver (same vendor subtree)
async function loadVehiclesForAssignment(driverId, driverVendorId) {
    try {
        console.log('🔄 Loading vehicles for assignment to driver', driverId);
        const select = document.getElementById('assignVehicleId');
        if (!select) {
            console.warn('⚠️ assignVehicleId select element not found');
            return;
        }
        
        // Get all vehicles
        let allVehicles = [];
        try {
            allVehicles = await apiCall('/vehicles');
            if (!Array.isArray(allVehicles)) {
                throw new Error('Response is not an array');
            }
            console.log(`   ✅ Got ${allVehicles.length} vehicles from /vehicles endpoint`);
        } catch (error) {
            console.warn('   ⚠️ /vehicles endpoint failed, trying vendor-by-vendor:', error.message);
            // Fallback: Get vehicles from all vendors
            try {
                const allVendors = await apiCall('/vendors');
                if (Array.isArray(allVendors) && allVendors.length > 0) {
                    const vehicles = [];
                    for (const vendor of allVendors) {
                        try {
                            const vendorVehicles = await apiCall(`/vehicles/vendor/${vendor.id}`);
                            if (Array.isArray(vendorVehicles)) {
                                vehicles.push(...vendorVehicles);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Failed to load vehicles for vendor ${vendor.id}:`, e.message);
                        }
                    }
                    allVehicles = vehicles;
                    console.log(`   ✅ Got ${allVehicles.length} vehicles from all vendors`);
                }
            } catch (error2) {
                console.error('   ❌ Failed to load vehicles:', error2);
                allVehicles = [];
            }
        }
        
        // Filter: Only show ACTIVE vehicles (required for assignment)
        const activeVehicles = allVehicles.filter(v => v.status === 'ACTIVE');
        console.log(`   📊 Found ${activeVehicles.length} active vehicles out of ${allVehicles.length} total`);
        
        // Remove duplicates
        const uniqueVehicles = activeVehicles.filter((v, index, self) => 
            v && v.id && index === self.findIndex(v2 => v2 && v2.id === v.id)
        );
        
        // Populate dropdown with vehicle info
        select.innerHTML = '<option value="">Select Vehicle</option>';
        
        if (uniqueVehicles.length === 0) {
            select.innerHTML = '<option value="">No active vehicles available</option>';
            select.disabled = true;
            console.warn('   ⚠️ No active vehicles found for assignment');
            return;
        }
        
        uniqueVehicles.forEach(v => {
            const vendorInfo = v.vendor ? `${v.vendor.name} (${v.vendor.type})` : 'Unknown Vendor';
            select.innerHTML += `<option value="${v.id}">${v.registrationNumber || 'N/A'} - ${v.model || 'N/A'} [${vendorInfo}]</option>`;
        });
        
        console.log(`   ✅ Populated ${uniqueVehicles.length} active vehicles in dropdown`);
        
    } catch (error) {
        console.error('❌ Error loading vehicles for assignment:', error);
        const select = document.getElementById('assignVehicleId');
        if (select) {
            select.innerHTML = '<option value="">Error loading vehicles</option>';
            select.disabled = true;
        }
    }
}

// Save driver-vehicle assignment
async function saveDriverVehicleAssignment(e, driverId) {
    e.preventDefault();
    
    const vehicleId = document.getElementById('assignVehicleId').value;
    
    if (!vehicleId) {
        showErrorMessage('Please select a vehicle');
        return;
    }
    
    try {
        console.log(`🔄 Assigning driver ${driverId} to vehicle ${vehicleId}...`);
        
        const result = await apiCall(`/drivers/${driverId}/assign-vehicle?vehicleId=${vehicleId}`, {
            method: 'POST'
        });
        
        console.log('✅ Assignment successful:', result);
        showSuccessMessage(`Driver successfully assigned to vehicle: ${result.vehicle?.registrationNumber || 'N/A'}`);
        
        // Close modal
        closeModal();
        
        // Reload drivers list after a short delay
        setTimeout(() => {
            loadDrivers();
        }, 500);
        
    } catch (error) {
        console.error('❌ Assignment failed:', error);
        let errorMessage = error.message || 'Failed to assign driver to vehicle';
        
        // Provide user-friendly error messages
        if (errorMessage.includes('same vendor hierarchy')) {
            errorMessage = 'Cannot assign: Driver and vehicle must be from the same vendor subtree. Please select a vehicle from the same vendor or a related vendor (parent/child).';
        } else if (errorMessage.includes('inactive vehicle')) {
            errorMessage = 'Cannot assign: Vehicle must be ACTIVE. Please activate the vehicle first.';
        }
        
        showErrorMessage(errorMessage);
    }
}

function showDocumentModal(documentId = null) {
    const isEdit = documentId !== null;
    const title = isEdit ? 'Edit Document' : 'Upload Document';
    
    const form = `
        <form id="documentForm" onsubmit="saveDocument(event, ${documentId || 'null'})">
            <div class="form-group">
                <label>Document Type *</label>
                <select id="documentType" class="form-control" required>
                    <option value="">Select Type</option>
                    <option value="DRIVING_LICENSE">Driving License</option>
                    <option value="VEHICLE_REGISTRATION">Vehicle Registration</option>
                    <option value="PERMIT">Permit</option>
                    <option value="POLLUTION_CERTIFICATE">Pollution Certificate</option>
                    <option value="INSURANCE">Insurance</option>
                </select>
            </div>
            <div class="form-group">
                <label>Associate With</label>
                <select id="documentEntityType" class="form-control" onchange="toggleDocumentEntity()">
                    <option value="">Select Entity</option>
                    <option value="driver">Driver</option>
                    <option value="vehicle">Vehicle</option>
                </select>
            </div>
            <div class="form-group" id="driverSelectGroup" style="display:none;">
                <label>Select Driver</label>
                <select id="documentDriverId" class="form-control">
                    <option value="">Select Driver</option>
                </select>
            </div>
            <div class="form-group" id="vehicleSelectGroup" style="display:none;">
                <label>Select Vehicle</label>
                <select id="documentVehicleId" class="form-control">
                    <option value="">Select Vehicle</option>
                </select>
            </div>
            <div class="form-group">
                <label>File Name *</label>
                <input type="text" id="documentFileName" class="form-control" required>
            </div>
            <div class="form-group">
                <label>File Path *</label>
                <input type="text" id="documentFilePath" class="form-control" required placeholder="/uploads/documents/example.pdf">
            </div>
            <div class="form-group">
                <label>Expiry Date *</label>
                <input type="date" id="documentExpiryDate" class="form-control" required>
            </div>
            <div class="form-group">
                <label>Remarks</label>
                <textarea id="documentRemarks" class="form-control" rows="3"></textarea>
            </div>
            <div class="form-actions">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-upload"></i> ${isEdit ? 'Update' : 'Upload'} Document
                </button>
                <button type="button" class="btn btn-secondary" onclick="closeModal()">Cancel</button>
            </div>
        </form>
    `;
    showModal(title, form);
    
    // Wait a bit for modal to render before loading dropdowns
    setTimeout(() => {
        loadDriversForDocument();
        loadVehiclesForDocument();
    }, 100);
}

function showDelegationModal(delegationId = null) {
    const isEdit = delegationId !== null;
    const title = isEdit ? 'Edit Delegation' : 'Create Delegation';
    
    let superVendorOptions = '<option value="">Select Super Vendor</option>';
    let delegatedVendorOptions = '<option value="">Select Delegated Vendor</option>';
    
    // Get vendors - try simple endpoint first
    Promise.resolve()
        .then(async () => {
            try {
                const vendors = await apiCall('/vendors');
                return Array.isArray(vendors) ? vendors : [];
            } catch (error) {
                console.warn('All vendors endpoint failed, trying hierarchy:', error);
                try {
                    const vendors = await apiCall('/vendors/1/hierarchy');
                    return Array.isArray(vendors) ? vendors : [];
                } catch (error2) {
                    console.warn('Hierarchy also failed, using fallback:', error2);
                    // Try to get all vendors individually (up to 50)
                    const vendorPromises = [];
                    for (let i = 1; i <= 50; i++) {
                        vendorPromises.push(apiCall(`/vendors/${i}`).catch(() => null));
                    }
                    const vendorResults = await Promise.all(vendorPromises);
                    return vendorResults.filter(v => v !== null && v !== undefined);
                }
            }
        })
        .then(vendors => {
            vendors.forEach(v => {
                if (v.type === 'SUPER') {
                    superVendorOptions += `<option value="${v.id}">${v.name}</option>`;
                } else {
                    delegatedVendorOptions += `<option value="${v.id}">${v.name} (${v.type})</option>`;
                }
            });
            
            const form = `
                <form id="delegationForm" onsubmit="saveDelegation(event, ${delegationId || 'null'})">
                    <div class="form-group">
                        <label>Super Vendor *</label>
                        <select id="superVendorId" class="form-control" required>
                            ${superVendorOptions}
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Delegated Vendor *</label>
                        <select id="delegatedVendorId" class="form-control" required>
                            ${delegatedVendorOptions}
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Delegation Scopes *</label>
                        <div class="checkbox-group">
                            <label><input type="checkbox" name="scopes" value="CAN_MANAGE_DRIVERS"> Manage Drivers</label>
                            <label><input type="checkbox" name="scopes" value="CAN_MANAGE_VEHICLES"> Manage Vehicles</label>
                            <label><input type="checkbox" name="scopes" value="CAN_VIEW_REPORTS"> View Reports</label>
                            <label><input type="checkbox" name="scopes" value="CAN_APPROVE_DOCUMENTS"> Approve Documents</label>
                            <label><input type="checkbox" name="scopes" value="CAN_MANAGE_SUB_VENDORS"> Manage Sub Vendors</label>
                        </div>
                    </div>
                    <div class="form-actions">
                        <button type="submit" class="btn btn-primary">
                            <i class="fas fa-save"></i> ${isEdit ? 'Update' : 'Create'} Delegation
                        </button>
                        <button type="button" class="btn btn-secondary" onclick="closeModal()">Cancel</button>
                    </div>
                </form>
            `;
            showModal(title, form);
            
            if (isEdit) {
                loadDelegationForEdit(delegationId);
            }
        })
        .catch(error => {
            showModal(title, `<p>Error loading form: ${error.message}</p>`);
        });
}

// Save Functions
async function saveVendor(e, vendorId) {
    e.preventDefault();
    const formData = {
        name: document.getElementById('vendorName').value,
        type: document.getElementById('vendorType').value,
        address: document.getElementById('vendorAddress').value,
        contactNumber: document.getElementById('vendorContact').value,
        email: document.getElementById('vendorEmail').value
    };
    
    const parentVendorId = document.getElementById('parentVendorId').value;
    let url = vendorId ? `/vendors/${vendorId}` : `/vendors`;
    if (!vendorId && parentVendorId) {
        url += `?parentVendorId=${parentVendorId}`;
    }
    const method = vendorId ? 'PUT' : 'POST';
    
    try {
        console.log('Saving vendor:', formData);
        console.log('API URL:', url, 'Method:', method);
        
        const result = await apiCall(url, {
            method: method,
            body: JSON.stringify(formData)
        });
        
        console.log('✅ Vendor saved successfully:', result);
        console.log('   Vendor ID:', result.id);
        console.log('   Vendor Name:', result.name);
        showSuccessMessage(vendorId ? 'Vendor updated successfully!' : 'Vendor created successfully!');
        closeModal();
        
        // Force reload vendors after a delay to ensure backend has processed
        setTimeout(() => {
            console.log('🔄 Reloading vendors after save...');
            // Ensure we're on vendors page
            const vendorsPage = document.getElementById('vendorsPage');
            if (vendorsPage) {
                navigateToPage('vendors');
            }
            // Additional delay to ensure page is ready
            setTimeout(() => {
                console.log('   Loading vendors data...');
                loadVendors();
            }, 300);
        }, 1500);
    } catch (error) {
        let errorMessage = error.message;
        
        // Provide user-friendly error messages
        if (errorMessage.includes('Unique index') || errorMessage.includes('unique constraint') || errorMessage.includes('UK_')) {
            if (errorMessage.includes('EMAIL')) {
                errorMessage = 'A vendor with this email already exists. Please use a different email address.';
            } else if (errorMessage.includes('NAME')) {
                errorMessage = 'A vendor with this name already exists. Please use a different name.';
            } else {
                errorMessage = 'This vendor already exists. Please check the name or email.';
            }
        } else if (errorMessage.includes('constraint') || errorMessage.includes('violation')) {
            errorMessage = 'Validation error: This vendor may already exist or have invalid data.';
        }
        
        showErrorMessage('Error saving vendor: ' + errorMessage);
    }
}

async function saveVehicle(e, vehicleId) {
    e.preventDefault();
    const vendorId = document.getElementById('vehicleVendorId').value;
    const formData = {
        registrationNumber: document.getElementById('vehicleRegNumber').value,
        model: document.getElementById('vehicleModel').value,
        seatingCapacity: parseInt(document.getElementById('vehicleCapacity').value),
        fuelType: document.getElementById('vehicleFuelType').value,
        status: document.getElementById('vehicleStatus').value
    };
    
    const url = vehicleId ? `/vehicles/${vehicleId}` : `/vehicles?vendorId=${vendorId}`;
    const method = vehicleId ? 'PUT' : 'POST';
    
    try {
        console.log('Saving vehicle:', formData);
        console.log('API URL:', url, 'Method:', method);
        
        const result = await apiCall(url, {
            method: method,
            body: JSON.stringify(formData)
        });
        
        console.log('✅ Vehicle saved successfully:', result);
        console.log('   Vehicle ID:', result.id);
        console.log('   Registration:', result.registrationNumber);
        console.log('   Vendor ID:', result.vendor?.id || vendorId);
        const savedVehicleId = result.id;
        const savedVendorId = result.vendor?.id || vendorId;
        
        showSuccessMessage(vehicleId ? 'Vehicle updated successfully!' : 'Vehicle created successfully!');
        closeModal();
        
        // Verify the vehicle was actually saved by fetching it directly
        console.log('🔍 Verifying vehicle was saved...');
        setTimeout(async () => {
            try {
                const verifiedVehicle = await apiCall(`/vehicles/${savedVehicleId}`);
                console.log('   ✅ Vehicle verified in database:', verifiedVehicle.registrationNumber);
            } catch (e) {
                console.warn('   ⚠️ Could not verify vehicle immediately:', e.message);
            }
        }, 300);
        
        // Force reload vehicles multiple times with increasing delays
        console.log('🔄 Starting aggressive vehicle reload sequence...');
        
        // Reload 1 - Immediate (300ms)
        setTimeout(() => {
            console.log('   🔄 Reload 1: Immediate reload (300ms)...');
            loadVehicles();
        }, 300);
        
        // Reload 2 - After short delay (800ms)
        setTimeout(() => {
            console.log('   🔄 Reload 2: Short delay reload (800ms)...');
            loadVehicles();
        }, 800);
        
        // Reload 3 - After navigation (1500ms)
        setTimeout(() => {
            console.log('   🔄 Reload 3: After navigation (1500ms)...');
            const vehiclesPage = document.getElementById('vehiclesPage');
            if (vehiclesPage) {
                navigateToPage('vehicles');
            }
            setTimeout(() => {
                loadVehicles();
            }, 200);
        }, 1500);
        
        // Reload 4 - Final check (2500ms)
        setTimeout(() => {
            console.log('   🔄 Reload 4: Final check (2500ms)...');
            loadVehicles();
        }, 2500);
        
        // Reload 5 - Extra safety check (4000ms)
        setTimeout(() => {
            console.log('   🔄 Reload 5: Extra safety check (4000ms)...');
            loadVehicles();
        }, 4000);
    } catch (error) {
        console.error('Error saving vehicle:', error);
        
        // Provide user-friendly error messages
        let errorMessage = error.message;
        
        if (errorMessage.includes('Cannot activate non-compliant vehicle') || 
            errorMessage.includes('non-compliant vehicle')) {
            errorMessage = 'Cannot activate vehicle: Vehicle must have approved documents (Vehicle Registration and Pollution Certificate) before it can be activated. Please set status to "Inactive" and upload the required documents first.';
        } else if (errorMessage.includes('registration number already exists') || 
                   errorMessage.includes('already exists')) {
            errorMessage = 'A vehicle with this registration number already exists. Please use a different registration number.';
        } else if (errorMessage.includes('Vendor not found')) {
            errorMessage = 'Selected vendor not found. Please select a valid vendor.';
        }
        
        showErrorMessage('Error saving vehicle: ' + errorMessage);
    }
}

async function saveDriver(e, driverId) {
    e.preventDefault();
    const vendorId = document.getElementById('driverVendorId').value;
    const formData = {
        name: document.getElementById('driverName').value,
        licenseNumber: document.getElementById('driverLicense').value,
        contactNumber: document.getElementById('driverContact').value,
        email: document.getElementById('driverEmail').value,
        status: document.getElementById('driverStatus').value
    };
    
    const url = driverId ? `/drivers/${driverId}` : `/drivers?vendorId=${vendorId}`;
    const method = driverId ? 'PUT' : 'POST';
    
    try {
        console.log('Saving driver:', formData);
        console.log('API URL:', url, 'Method:', method);
        
        const result = await apiCall(url, {
            method: method,
            body: JSON.stringify(formData)
        });
        
        console.log('✅ Driver saved successfully:', result);
        console.log('   Driver ID:', result.id);
        console.log('   Name:', result.name);
        console.log('   License:', result.licenseNumber);
        console.log('   Vendor ID:', result.vendor?.id || vendorId);
        const savedDriverId = result.id;
        const savedVendorId = result.vendor?.id || vendorId;
        
        showSuccessMessage(driverId ? 'Driver updated successfully!' : 'Driver created successfully!');
        closeModal();
        
        // Verify the driver was actually saved by fetching it directly
        console.log('🔍 Verifying driver was saved...');
        setTimeout(async () => {
            try {
                const verifiedDriver = await apiCall(`/drivers/${savedDriverId}`);
                console.log('   ✅ Driver verified in database:', verifiedDriver.name);
            } catch (e) {
                console.warn('   ⚠️ Could not verify driver immediately:', e.message);
            }
        }, 300);
        
        // Force reload drivers multiple times with increasing delays
        console.log('🔄 Starting aggressive driver reload sequence...');
        
        // Reload 1 - Immediate (300ms)
        setTimeout(() => {
            console.log('   🔄 Reload 1: Immediate reload (300ms)...');
            loadDrivers();
        }, 300);
        
        // Reload 2 - After short delay (800ms)
        setTimeout(() => {
            console.log('   🔄 Reload 2: Short delay reload (800ms)...');
            loadDrivers();
        }, 800);
        
        // Reload 3 - After navigation (1500ms)
        setTimeout(() => {
            console.log('   🔄 Reload 3: After navigation (1500ms)...');
            const driversPage = document.getElementById('driversPage');
            if (driversPage) {
                navigateToPage('drivers');
            }
            setTimeout(() => {
                loadDrivers();
            }, 200);
        }, 1500);
        
        // Reload 4 - Final check (2500ms)
        setTimeout(() => {
            console.log('   🔄 Reload 4: Final check (2500ms)...');
            loadDrivers();
        }, 2500);
        
        // Reload 5 - Extra safety check (4000ms)
        setTimeout(() => {
            console.log('   🔄 Reload 5: Extra safety check (4000ms)...');
            loadDrivers();
        }, 4000);
    } catch (error) {
        console.error('Error saving driver:', error);
        
        // Provide user-friendly error messages
        let errorMessage = error.message;
        
        if (errorMessage.includes('Cannot activate non-compliant driver') || 
            errorMessage.includes('non-compliant driver')) {
            errorMessage = 'Cannot activate driver: Driver must have an approved Driving License document before they can be set to "Available". Please set status to "Unavailable" and upload the required documents first.';
        } else if (errorMessage.includes('license number already exists') || 
                   errorMessage.includes('already exists')) {
            errorMessage = 'A driver with this license number already exists. Please use a different license number.';
        } else if (errorMessage.includes('Vendor not found')) {
            errorMessage = 'Selected vendor not found. Please select a valid vendor.';
        }
        
        showErrorMessage('Error saving driver: ' + errorMessage);
    }
}

async function saveDocument(e, documentId) {
    e.preventDefault();
    const driverId = document.getElementById('documentDriverId').value || null;
    const vehicleId = document.getElementById('documentVehicleId').value || null;
    
    if (!driverId && !vehicleId) {
        showErrorMessage('Please select either a driver or vehicle');
        return;
    }
    
    const formData = {
        type: document.getElementById('documentType').value,
        fileName: document.getElementById('documentFileName').value,
        filePath: document.getElementById('documentFilePath').value,
        expiryDate: document.getElementById('documentExpiryDate').value,
        remarks: document.getElementById('documentRemarks').value
    };
    
    const url = documentId ? `/documents/${documentId}` : `/documents${driverId ? '?driverId=' + driverId : '?vehicleId=' + vehicleId}`;
    const method = documentId ? 'PUT' : 'POST';
    
    try {
        console.log('Saving document:', formData);
        console.log('API URL:', url, 'Method:', method);
        
        const result = await apiCall(url, {
            method: method,
            body: JSON.stringify(formData)
        });
        
        console.log('Document saved successfully:', result);
        showSuccessMessage(documentId ? 'Document updated successfully!' : 'Document uploaded successfully!');
        closeModal();
        
        // Force reload documents after a short delay
        setTimeout(() => {
            console.log('Reloading documents after save...');
            navigateToPage('documents');
            loadDocuments();
        }, 1000);
    } catch (error) {
        console.error('Error saving document:', error);
        showErrorMessage('Error saving document: ' + error.message);
    }
}

async function saveDelegation(e, delegationId) {
    e.preventDefault();
    const scopes = Array.from(document.querySelectorAll('input[name="scopes"]:checked')).map(cb => cb.value);
    
    if (scopes.length === 0) {
        showErrorMessage('Please select at least one delegation scope');
        return;
    }
    
    const superVendorId = document.getElementById('superVendorId').value;
    const delegatedVendorId = document.getElementById('delegatedVendorId').value;
    
    const url = `/delegations?superVendorId=${superVendorId}&delegatedVendorId=${delegatedVendorId}`;
    
    try {
        console.log('Saving delegation:', { scopes, superVendorId, delegatedVendorId });
        console.log('API URL:', url);
        
        const result = await apiCall(url, {
            method: 'POST',
            body: JSON.stringify(scopes)
        });
        
        console.log('✅ Delegation saved successfully:', result);
        console.log('   Delegation ID:', result.id);
        console.log('   Super Vendor:', result.superVendor?.name || result.superVendor);
        console.log('   Delegated Vendor:', result.delegatedVendor?.name || result.delegatedVendor);
        const savedDelegationId = result.id;
        
        showSuccessMessage('Delegation created successfully!');
        closeModal();
        
        // Verify the delegation was actually saved by fetching it directly
        console.log('🔍 Verifying delegation was saved...');
        setTimeout(async () => {
            try {
                const verifiedDelegation = await apiCall(`/delegations/super-vendor/${result.superVendor?.id || 1}`);
                if (Array.isArray(verifiedDelegation)) {
                    const found = verifiedDelegation.find(d => d.id === savedDelegationId);
                    if (found) {
                        console.log('   ✅ Delegation verified in database');
                    }
                }
            } catch (e) {
                console.warn('   ⚠️ Could not verify delegation immediately:', e.message);
            }
        }, 300);
        
        // Force reload delegations multiple times with increasing delays
        console.log('🔄 Starting aggressive delegation reload sequence...');
        
        // Reload 1 - Immediate (300ms)
        setTimeout(() => {
            console.log('   🔄 Reload 1: Immediate reload (300ms)...');
            loadDelegations();
        }, 300);
        
        // Reload 2 - After short delay (800ms)
        setTimeout(() => {
            console.log('   🔄 Reload 2: Short delay reload (800ms)...');
            loadDelegations();
        }, 800);
        
        // Reload 3 - After navigation (1500ms)
        setTimeout(() => {
            console.log('   🔄 Reload 3: After navigation (1500ms)...');
            const delegationsPage = document.getElementById('delegationsPage');
            if (delegationsPage) {
                navigateToPage('delegations');
            }
            setTimeout(() => {
                loadDelegations();
            }, 200);
        }, 1500);
        
        // Reload 4 - Final check (2500ms)
        setTimeout(() => {
            console.log('   🔄 Reload 4: Final check (2500ms)...');
            loadDelegations();
        }, 2500);
        
        // Reload 5 - Extra safety check (4000ms)
        setTimeout(() => {
            console.log('   🔄 Reload 5: Extra safety check (4000ms)...');
            loadDelegations();
        }, 4000);
    } catch (error) {
        console.error('Error saving delegation:', error);
        showErrorMessage('Error saving delegation: ' + error.message);
    }
}

// Load for Edit Functions
async function loadVendorForEdit(vendorId) {
    try {
        const vendor = await apiCall(`/vendors/${vendorId}`);
        document.getElementById('vendorName').value = vendor.name || '';
        document.getElementById('vendorType').value = vendor.type || '';
        document.getElementById('parentVendorId').value = vendor.parentVendor?.id || '';
        document.getElementById('vendorAddress').value = vendor.address || '';
        document.getElementById('vendorContact').value = vendor.contactNumber || '';
        document.getElementById('vendorEmail').value = vendor.email || '';
    } catch (error) {
        showErrorMessage('Error loading vendor: ' + error.message);
    }
}

async function loadVehicleForEdit(vehicleId) {
    try {
        const vehicle = await apiCall(`/vehicles/${vehicleId}`);
        document.getElementById('vehicleVendorId').value = vehicle.vendor?.id || '';
        document.getElementById('vehicleRegNumber').value = vehicle.registrationNumber || '';
        document.getElementById('vehicleModel').value = vehicle.model || '';
        document.getElementById('vehicleCapacity').value = vehicle.seatingCapacity || '';
        document.getElementById('vehicleFuelType').value = vehicle.fuelType || '';
        document.getElementById('vehicleStatus').value = vehicle.status || 'INACTIVE';
    } catch (error) {
        showErrorMessage('Error loading vehicle: ' + error.message);
    }
}

async function loadDriverForEdit(driverId) {
    try {
        const driver = await apiCall(`/drivers/${driverId}`);
        document.getElementById('driverVendorId').value = driver.vendor?.id || '';
        document.getElementById('driverName').value = driver.name || '';
        document.getElementById('driverLicense').value = driver.licenseNumber || '';
        document.getElementById('driverContact').value = driver.contactNumber || '';
        document.getElementById('driverEmail').value = driver.email || '';
        document.getElementById('driverStatus').value = driver.status || 'UNAVAILABLE';
    } catch (error) {
        showErrorMessage('Error loading driver: ' + error.message);
    }
}

// Helper Functions
function toggleDocumentEntity() {
    const entityType = document.getElementById('documentEntityType').value;
    document.getElementById('driverSelectGroup').style.display = entityType === 'driver' ? 'block' : 'none';
    document.getElementById('vehicleSelectGroup').style.display = entityType === 'vehicle' ? 'block' : 'none';
    
    // Reload dropdowns when entity type changes to ensure they're populated
    if (entityType === 'driver') {
        setTimeout(() => loadDriversForDocument(), 50);
    } else if (entityType === 'vehicle') {
        setTimeout(() => loadVehiclesForDocument(), 50);
    }
}

async function loadDriversForDocument() {
    try {
        console.log('🔄 Loading drivers for document form...');
        const select = document.getElementById('documentDriverId');
        if (!select) {
            console.warn('⚠️ documentDriverId select element not found');
            return;
        }
        
        // Try to get ALL drivers directly first
        let drivers = [];
        try {
            console.log('   Trying /drivers endpoint...');
            drivers = await apiCall('/drivers');
            if (!Array.isArray(drivers)) {
                throw new Error('Response is not an array');
            }
            console.log(`   ✅ Got ${drivers.length} drivers from /drivers endpoint`);
        } catch (error) {
            console.warn('   ⚠️ /drivers endpoint failed, trying vendor-by-vendor:', error.message);
            // Fallback: Get drivers from all vendors
            try {
                const allVendors = await apiCall('/vendors');
                if (Array.isArray(allVendors) && allVendors.length > 0) {
                    const allDrivers = [];
                    for (const vendor of allVendors) {
                        try {
                            const vendorDrivers = await apiCall(`/drivers/vendor/${vendor.id}`);
                            if (Array.isArray(vendorDrivers)) {
                                allDrivers.push(...vendorDrivers);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Failed to load drivers for vendor ${vendor.id}:`, e.message);
                        }
                    }
                    drivers = allDrivers;
                    console.log(`   ✅ Got ${drivers.length} drivers from all vendors`);
                }
            } catch (error2) {
                console.error('   ❌ Failed to load drivers:', error2);
                // Last fallback: current user's vendor
                try {
                    const vendorId = currentUser.vendorId || 1;
                    drivers = await apiCall(`/drivers/vendor/${vendorId}`);
                    if (!Array.isArray(drivers)) {
                        drivers = [];
                    }
                    console.log(`   ✅ Got ${drivers.length} drivers from vendor ${vendorId}`);
                } catch (error3) {
                    console.error('   ❌ All methods failed:', error3);
                    drivers = [];
                }
            }
        }
        
        // Remove duplicates
        const uniqueDrivers = drivers.filter((d, index, self) => 
            d && d.id && index === self.findIndex(d2 => d2 && d2.id === d.id)
        );
        
        // Populate dropdown
        select.innerHTML = '<option value="">Select Driver</option>';
        uniqueDrivers.forEach(d => {
            select.innerHTML += `<option value="${d.id}">${d.name} (${d.licenseNumber || 'N/A'})</option>`;
        });
        
        console.log(`   ✅ Populated ${uniqueDrivers.length} drivers in dropdown`);
    } catch (error) {
        console.error('❌ Error loading drivers for document:', error);
        const select = document.getElementById('documentDriverId');
        if (select) {
            select.innerHTML = '<option value="">Error loading drivers</option>';
        }
    }
}

async function loadVehiclesForDocument() {
    try {
        console.log('🔄 Loading vehicles for document form...');
        const select = document.getElementById('documentVehicleId');
        if (!select) {
            console.warn('⚠️ documentVehicleId select element not found');
            return;
        }
        
        // Try to get ALL vehicles directly first
        let vehicles = [];
        try {
            console.log('   Trying /vehicles endpoint...');
            vehicles = await apiCall('/vehicles');
            if (!Array.isArray(vehicles)) {
                throw new Error('Response is not an array');
            }
            console.log(`   ✅ Got ${vehicles.length} vehicles from /vehicles endpoint`);
        } catch (error) {
            console.warn('   ⚠️ /vehicles endpoint failed, trying vendor-by-vendor:', error.message);
            // Fallback: Get vehicles from all vendors
            try {
                const allVendors = await apiCall('/vendors');
                if (Array.isArray(allVendors) && allVendors.length > 0) {
                    const allVehicles = [];
                    for (const vendor of allVendors) {
                        try {
                            const vendorVehicles = await apiCall(`/vehicles/vendor/${vendor.id}`);
                            if (Array.isArray(vendorVehicles)) {
                                allVehicles.push(...vendorVehicles);
                            }
                        } catch (e) {
                            console.warn(`   ⚠️ Failed to load vehicles for vendor ${vendor.id}:`, e.message);
                        }
                    }
                    vehicles = allVehicles;
                    console.log(`   ✅ Got ${vehicles.length} vehicles from all vendors`);
                }
            } catch (error2) {
                console.error('   ❌ Failed to load vehicles:', error2);
                // Last fallback: current user's vendor
                try {
                    const vendorId = currentUser.vendorId || 1;
                    vehicles = await apiCall(`/vehicles/vendor/${vendorId}`);
                    if (!Array.isArray(vehicles)) {
                        vehicles = [];
                    }
                    console.log(`   ✅ Got ${vehicles.length} vehicles from vendor ${vendorId}`);
                } catch (error3) {
                    console.error('   ❌ All methods failed:', error3);
                    vehicles = [];
                }
            }
        }
        
        // Remove duplicates
        const uniqueVehicles = vehicles.filter((v, index, self) => 
            v && v.id && index === self.findIndex(v2 => v2 && v2.id === v.id)
        );
        
        // Populate dropdown
        select.innerHTML = '<option value="">Select Vehicle</option>';
        uniqueVehicles.forEach(v => {
            select.innerHTML += `<option value="${v.id}">${v.registrationNumber || 'N/A'} (${v.model || 'N/A'})</option>`;
        });
        
        console.log(`   ✅ Populated ${uniqueVehicles.length} vehicles in dropdown`);
    } catch (error) {
        console.error('❌ Error loading vehicles for document:', error);
        const select = document.getElementById('documentVehicleId');
        if (select) {
            select.innerHTML = '<option value="">Error loading vehicles</option>';
        }
    }
}

function showSuccessMessage(message) {
    const div = document.createElement('div');
    div.className = 'success-message show';
    div.textContent = message;
    document.body.appendChild(div);
    setTimeout(() => div.remove(), 3000);
}

function showErrorMessage(message) {
    const div = document.createElement('div');
    div.className = 'error-message show';
    div.style.position = 'fixed';
    div.style.top = '20px';
    div.style.right = '20px';
    div.style.zIndex = '10000';
    div.style.padding = '15px 20px';
    div.style.borderRadius = '8px';
    div.style.boxShadow = '0 4px 12px rgba(0,0,0,0.15)';
    div.textContent = message;
    document.body.appendChild(div);
    setTimeout(() => div.remove(), 5000);
}


function viewVehicle(id) {
    apiCall(`/vehicles/${id}`)
        .then(vehicle => {
            const content = `
                <div class="view-details">
                    <h3>${vehicle.registrationNumber}</h3>
                    <p><strong>Model:</strong> ${vehicle.model}</p>
                    <p><strong>Capacity:</strong> ${vehicle.seatingCapacity} seats</p>
                    <p><strong>Fuel Type:</strong> ${vehicle.fuelType}</p>
                    <p><strong>Status:</strong> ${vehicle.status}</p>
                    <p><strong>Compliant:</strong> ${vehicle.compliant ? 'Yes' : 'No'}</p>
                    <p><strong>Vendor:</strong> ${vehicle.vendor ? vehicle.vendor.name : 'N/A'}</p>
                    <div class="form-actions" style="margin-top: 20px;">
                        <button class="btn btn-primary" onclick="showVehicleModal(${id}); closeModal(); setTimeout(() => showVehicleModal(${id}), 100);">
                            <i class="fas fa-edit"></i> Edit
                        </button>
                        <button class="btn btn-secondary" onclick="closeModal()">Close</button>
                    </div>
                </div>
            `;
            showModal('Vehicle Details', content);
        })
        .catch(error => {
            showErrorMessage('Error loading vehicle: ' + error.message);
        });
}

function viewDriver(id) {
    apiCall(`/drivers/${id}`)
        .then(driver => {
            const content = `
                <div class="view-details">
                    <h3>${driver.name}</h3>
                    <p><strong>License:</strong> ${driver.licenseNumber}</p>
                    <p><strong>Contact:</strong> ${driver.contactNumber}</p>
                    <p><strong>Email:</strong> ${driver.email || 'N/A'}</p>
                    <p><strong>Status:</strong> ${driver.status}</p>
                    <p><strong>Compliant:</strong> ${driver.compliant ? 'Yes' : 'No'}</p>
                    <p><strong>Vehicle:</strong> ${driver.vehicle ? driver.vehicle.registrationNumber : 'Not assigned'}</p>
                    <p><strong>Vendor:</strong> ${driver.vendor ? driver.vendor.name : 'N/A'}</p>
                    <div class="form-actions" style="margin-top: 20px;">
                        <button class="btn btn-primary" onclick="showDriverModal(${id}); closeModal(); setTimeout(() => showDriverModal(${id}), 100);">
                            <i class="fas fa-edit"></i> Edit
                        </button>
                        <button class="btn btn-secondary" onclick="closeModal()">Close</button>
                    </div>
                </div>
            `;
            showModal('Driver Details', content);
        })
        .catch(error => {
            showErrorMessage('Error loading driver: ' + error.message);
        });
}

// Auto-refresh connection status
setInterval(() => {
    fetch(`${API_BASE}/actuator/health`)
        .then(res => {
            const status = document.getElementById('connectionStatus');
            if (res.ok) {
                status.className = 'badge badge-success';
                status.innerHTML = '<i class="fas fa-circle"></i> Connected';
            } else {
                status.className = 'badge badge-danger';
                status.innerHTML = '<i class="fas fa-circle"></i> Disconnected';
            }
        })
        .catch(() => {
            const status = document.getElementById('connectionStatus');
            status.className = 'badge badge-danger';
            status.innerHTML = '<i class="fas fa-circle"></i> Disconnected';
        });
}, 5000);

