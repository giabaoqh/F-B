import { useState, useEffect } from "react";
import { Outlet, Link, useLocation } from "react-router-dom";
import {
  LayoutDashboard,
  Users,
  Package,
  ShoppingCart,
  FolderTree,
  Settings,
  Menu,
  X,
  Bell,
  ChevronDown,
  Building2,
  Box,
  Truck,
  Sun,
  Moon,
  UtensilsCrossed,
} from "lucide-react";
import * as DropdownMenu from "@radix-ui/react-dropdown-menu";
import * as Avatar from "@radix-ui/react-avatar";
import * as Separator from "@radix-ui/react-separator";
import useSignOut from "../../hooks/useSignOut";
import useAuthUser from "../../hooks/useAuthUser";
import useTheme from "../../hooks/useTheme";

const menuItems = [
  { icon: LayoutDashboard, label: "Dashboard", path: "/dashboard" },
  { icon: ShoppingCart, label: "Đơn hàng", path: "/orders" },
  { icon: Package, label: "Món ăn", path: "/products" },
  { icon: Box, label: "Combo", path: "/combos" },
  { icon: FolderTree, label: "Danh mục", path: "/categories" },
  { icon: Truck, label: "Tài xế", path: "/drivers" },
  { icon: Building2, label: "Chi nhánh", path: "/branches" },
  { icon: Users, label: "Người dùng", path: "/users" },
  { icon: Settings, label: "Cài đặt", path: "/settings" },
];

export default function AdminLayout() {
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const location = useLocation();
  const { signOutMutation } = useSignOut();
  const { authUser } = useAuthUser();
  const { isDark, toggleTheme } = useTheme();

  useEffect(() => {
    const handleResize = () => {
      setSidebarOpen(window.innerWidth >= 768);
    };
    handleResize();
    window.addEventListener("resize", handleResize);
    return () => window.removeEventListener("resize", handleResize);
  }, []);

  return (
    <div
      className="flex h-screen overflow-hidden"
      style={{ backgroundColor: "var(--bg-app)", color: "var(--text-base)" }}
    >
      {/* Mobile Overlay */}
      {mobileMenuOpen && (
        <div
          className="fixed inset-0 bg-black/50 backdrop-blur-[2px] z-40 lg:hidden"
          onClick={() => setMobileMenuOpen(false)}
        />
      )}

      {/* Sidebar */}
      <aside
        className={`${
          sidebarOpen ? "w-64" : "w-0 lg:w-20"
        } fixed lg:static inset-y-0 left-0 z-50 bg-white border-r border-gray-200 transition-all duration-300 flex flex-col ${
          !sidebarOpen && "hidden lg:flex"
        } ${
          mobileMenuOpen ? "translate-x-0" : "-translate-x-full lg:translate-x-0"
        }`}
      >
        {/* Brand */}
        <div className="h-16 flex items-center justify-between px-4 border-b border-gray-200 shrink-0">
          {sidebarOpen && (
            <Link to="/dashboard" className="flex items-center gap-2.5 min-w-0">
              <div className="w-9 h-9 rounded-xl bg-gradient-to-br from-orange-700 to-orange-500 flex items-center justify-center shadow-sm shrink-0">
                <UtensilsCrossed size={18} className="text-white" />
              </div>
              <div className="min-w-0">
                <p className="text-base font-extrabold text-gray-900 leading-tight truncate">
                  GuGuGaGa
                </p>
                <p className="text-[11px] font-semibold text-gray-500 uppercase tracking-wider">
                  Admin Console
                </p>
              </div>
            </Link>
          )}
          <button
            type="button"
            aria-label={sidebarOpen ? "Thu gọn menu" : "Mở rộng menu"}
            onClick={() => {
              setSidebarOpen(!sidebarOpen);
              setMobileMenuOpen(false);
            }}
            className="p-2 rounded-xl hover:bg-gray-100 transition-colors cursor-pointer"
          >
            {sidebarOpen ? <X size={18} /> : <Menu size={18} />}
          </button>
        </div>

        {/* Navigation */}
        <nav className="flex-1 overflow-y-auto p-3 space-y-1">
          {menuItems.map((item) => {
            const Icon = item.icon;
            const isActive = location.pathname === item.path;
            return (
              <Link
                key={item.path}
                to={item.path}
                onClick={() => setMobileMenuOpen(false)}
                className={`flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-sm transition-all ${
                  isActive
                    ? "bg-orange-700 text-white font-bold shadow-sm"
                    : "text-gray-700 font-medium hover:bg-gray-100"
                }`}
              >
                <Icon size={19} className="shrink-0" />
                {sidebarOpen && <span className="truncate">{item.label}</span>}
              </Link>
            );
          })}
        </nav>

        {/* User Profile */}
        {sidebarOpen && (
          <div className="p-4 border-t border-gray-200 shrink-0">
            <div className="flex items-center gap-3">
              <Avatar.Root className="inline-flex h-10 w-10 select-none items-center justify-center overflow-hidden rounded-full bg-gradient-to-br from-orange-600 to-orange-400 shrink-0">
                <Avatar.Fallback className="text-sm font-bold text-white">
                  {authUser?.name?.charAt(0)?.toUpperCase() ||
                    authUser?.fullName?.charAt(0)?.toUpperCase() ||
                    "AD"}
                </Avatar.Fallback>
              </Avatar.Root>
              <div className="flex-1 min-w-0">
                <p className="text-sm font-bold text-gray-900 truncate">
                  {authUser?.name || authUser?.fullName || "Admin"}
                </p>
                <p className="text-xs text-gray-500 truncate">
                  {authUser?.email || "admin@example.com"}
                </p>
              </div>
            </div>
          </div>
        )}
      </aside>

      {/* Main Content */}
      <div
        className="flex-1 flex flex-col overflow-hidden min-w-0"
        style={{ backgroundColor: "var(--bg-app)" }}
      >
        {/* Header */}
        <header
          className="h-16 border-b border-gray-200 flex items-center justify-between px-4 lg:px-6 shrink-0"
          style={{ backgroundColor: "var(--bg-surface)" }}
        >
          <button
            type="button"
            aria-label="Mở menu"
            onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
            className="lg:hidden p-2 rounded-xl hover:bg-gray-100 transition-colors cursor-pointer"
          >
            <Menu size={20} />
          </button>

          <div className="flex items-center gap-3 flex-1 min-w-0 ml-3 lg:ml-0">
            <span className="text-sm font-bold text-gray-900 truncate">
              {menuItems.find((m) => m.path === location.pathname)?.label || "GuGuGaGa Admin"}
            </span>
            <span className="hidden sm:inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-orange-50 text-orange-800 border border-orange-200 text-xs font-semibold">
              <span className="w-1.5 h-1.5 rounded-full bg-emerald-500" aria-hidden="true" />
              Đang hoạt động
            </span>
          </div>

          <div className="flex items-center gap-2 lg:gap-3">
            <button
              type="button"
              onClick={toggleTheme}
              className="p-2 rounded-xl hover:bg-gray-100 transition-colors cursor-pointer"
              title={isDark ? "Chuyển sang giao diện sáng" : "Chuyển sang giao diện tối"}
              aria-label="Đổi giao diện sáng tối"
            >
              {isDark ? (
                <Sun size={19} className="text-amber-400" />
              ) : (
                <Moon size={19} className="text-gray-600" />
              )}
            </button>

            <Link
              to="/orders"
              className="relative p-2 rounded-xl hover:bg-gray-100 transition-colors"
              title="Xem đơn hàng"
              aria-label="Xem đơn hàng"
            >
              <Bell size={19} className="text-gray-600" />
              <span className="absolute top-1.5 right-1.5 h-2 w-2 bg-orange-600 rounded-full"></span>
            </Link>

            <DropdownMenu.Root>
              <DropdownMenu.Trigger asChild>
                <button
                  type="button"
                  className="flex items-center gap-2 px-2 py-1.5 rounded-xl hover:bg-gray-100 transition-colors cursor-pointer"
                >
                  <Avatar.Root className="inline-flex h-8 w-8 select-none items-center justify-center overflow-hidden rounded-full bg-gradient-to-br from-orange-600 to-orange-400">
                    <Avatar.Fallback className="text-xs font-bold text-white">
                      {authUser?.name?.charAt(0)?.toUpperCase() ||
                        authUser?.fullName?.charAt(0)?.toUpperCase() ||
                        "AD"}
                    </Avatar.Fallback>
                  </Avatar.Root>
                  <ChevronDown size={15} className="text-gray-600 hidden lg:block" />
                </button>
              </DropdownMenu.Trigger>
              <DropdownMenu.Portal>
                <DropdownMenu.Content
                  className="min-w-[200px] bg-white rounded-xl shadow-lg border border-gray-200 p-1.5 z-50"
                  sideOffset={5}
                >
                  <DropdownMenu.Item asChild>
                    <Link
                      to="/settings"
                      className="block px-3 py-2 text-sm text-gray-700 hover:bg-gray-100 rounded-lg cursor-pointer outline-none"
                    >
                      Cài đặt
                    </Link>
                  </DropdownMenu.Item>
                  <Separator.Root className="h-px bg-gray-200 my-1" />
                  <DropdownMenu.Item
                    className="px-3 py-2 text-sm text-red-600 font-semibold hover:bg-red-50 rounded-lg cursor-pointer outline-none"
                    onClick={() => signOutMutation()}
                  >
                    Đăng xuất
                  </DropdownMenu.Item>
                </DropdownMenu.Content>
              </DropdownMenu.Portal>
            </DropdownMenu.Root>
          </div>
        </header>

        {/* Page Content */}
        <main
          className="flex-1 overflow-y-auto p-4 lg:p-6"
          style={{ backgroundColor: "var(--bg-app)" }}
        >
          <Outlet />
        </main>
      </div>
    </div>
  );
}
