import {
  Users,
  Package,
  DollarSign,
  ShoppingCart,
  ArrowUpRight,
  ArrowDownRight,
  Clock,
  ChevronRight,
} from "lucide-react";
import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { dashboardService } from "../services/dashboardService";

export default function Dashboard() {
  const [statsData, setStatsData] = useState({
    totalRevenue: 0,
    totalUsers: 0,
    totalProducts: 0,
    totalOrders: 0,
  });
  const [recentOrders, setRecentOrders] = useState([]);
  const [activities, setActivities] = useState([]);
  const [loading, setLoading] = useState(true);
  const [revenuePeriod, setRevenuePeriod] = useState("all");

  useEffect(() => {
    const fetchStats = async () => {
      try {
        const response = await dashboardService.getStats();
        if (response.success) {
          setStatsData(response.data);
          setRecentOrders(response.data.recentOrders || []);
          setActivities(response.data.activities || []);
        }
      } catch (error) {
        console.error("Failed to fetch dashboard stats:", error);
      } finally {
        setLoading(false);
      }
    };
    fetchStats();
    const timer = setInterval(fetchStats, 10000);
    return () => clearInterval(timer);
  }, []);

  const getRevenueData = () => {
    switch (revenuePeriod) {
      case "today":
        return {
          title: "Doanh thu hôm nay",
          value: (statsData.revenueToday || 0).toLocaleString("vi-VN") + "₫",
        };
      case "week":
        return {
          title: "Doanh thu tuần này",
          value: (statsData.revenueThisWeek || 0).toLocaleString("vi-VN") + "₫",
        };
      case "month":
        return {
          title: "Doanh thu tháng này",
          value: (statsData.revenueThisMonth || 0).toLocaleString("vi-VN") + "₫",
        };
      case "year":
        return {
          title: "Doanh thu năm nay",
          value: (statsData.revenueThisYear || 0).toLocaleString("vi-VN") + "₫",
        };
      default:
        return {
          title: "Tổng doanh thu",
          value: (statsData.totalRevenue || 0).toLocaleString("vi-VN") + "₫",
        };
    }
  };

  const revenueInfo = getRevenueData();

  const stats = [
    {
      title: revenueInfo.title,
      value: revenueInfo.value,
      change: "+0%",
      trend: "up",
      icon: DollarSign,
      iconBg: "bg-emerald-600",
      isRevenue: true,
    },
    {
      title: "Khách hàng",
      value: statsData.totalUsers,
      change: "+0%",
      trend: "up",
      icon: Users,
      iconBg: "bg-blue-600",
    },
    {
      title: "Món ăn",
      value: statsData.totalProducts,
      change: "+0%",
      trend: "up",
      icon: Package,
      iconBg: "bg-purple-600",
    },
    {
      title: "Đơn hàng",
      value: statsData.totalOrders,
      change: "+0%",
      trend: "up",
      icon: ShoppingCart,
      iconBg: "bg-orange-600",
    },
  ];

  if (loading) {
    return (
      <div className="py-20 text-center text-gray-500 text-sm font-medium">
        Đang tải dữ liệu tổng quan...
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-end sm:justify-between gap-3">
        <div>
          <h1 className="text-2xl lg:text-3xl font-extrabold text-gray-900 tracking-tight">
            Tổng quan vận hành
          </h1>
          <p className="text-gray-600 mt-1 text-sm">
            Theo dõi doanh thu, đơn hàng và hoạt động của hệ thống đặt món GuGuGaGa.
          </p>
        </div>
        <Link
          to="/orders"
          className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-orange-700 text-white text-sm font-bold hover:bg-orange-800 transition-colors shadow-sm self-start"
        >
          <Clock size={16} />
          <span>Quản lý đơn hàng</span>
          <ChevronRight size={16} />
        </Link>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4 lg:gap-5">
        {stats.map((stat) => {
          const Icon = stat.icon;
          return (
            <div
              key={stat.title}
              className="bg-white rounded-2xl shadow-sm border border-gray-200 p-5 hover:shadow-md transition-shadow"
            >
              <div className="flex items-start justify-between gap-3">
                <div className="flex-1 min-w-0">
                  <div className="flex items-center justify-between gap-2">
                    <p className="text-xs font-semibold uppercase tracking-wider text-gray-500 truncate">
                      {stat.title}
                    </p>
                    {stat.isRevenue && (
                      <select
                        value={revenuePeriod}
                        onChange={(e) => setRevenuePeriod(e.target.value)}
                        className="text-xs bg-gray-50 border border-gray-200 rounded-lg px-2 py-1 text-gray-700 focus:outline-none focus:ring-2 focus:ring-orange-500 cursor-pointer"
                      >
                        <option value="all">Tất cả</option>
                        <option value="today">Hôm nay</option>
                        <option value="week">Tuần này</option>
                        <option value="month">Tháng này</option>
                        <option value="year">Năm nay</option>
                      </select>
                    )}
                  </div>
                  <p className="text-2xl font-extrabold text-gray-900 mt-2 truncate">
                    {stat.value}
                  </p>
                  <div className="flex items-center gap-1 mt-2">
                    {stat.trend === "up" ? (
                      <ArrowUpRight size={15} className="text-emerald-600" />
                    ) : (
                      <ArrowDownRight size={15} className="text-red-600" />
                    )}
                    <span
                      className={`text-xs font-semibold ${
                        stat.trend === "up" ? "text-emerald-600" : "text-red-600"
                      }`}
                    >
                      {stat.change}
                    </span>
                    <span className="text-xs text-gray-500">so với kỳ trước</span>
                  </div>
                </div>
                <div className={`${stat.iconBg} p-3 rounded-xl shadow-sm shrink-0`}>
                  <Icon size={21} className="text-white" />
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Recent Orders & Activity */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-5">
        <div className="bg-white rounded-2xl shadow-sm border border-gray-200 p-5">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-base font-bold text-gray-900">Đơn hàng gần đây</h2>
            <Link
              to="/orders"
              className="text-sm text-orange-700 hover:text-orange-800 font-semibold inline-flex items-center gap-0.5"
            >
              Xem tất cả
              <ChevronRight size={16} />
            </Link>
          </div>
          <div className="space-y-3">
            {recentOrders.length === 0 ? (
              <p className="text-sm text-gray-500 py-6 text-center">Chưa có đơn hàng nào</p>
            ) : (
              recentOrders.map((order) => (
                <Link
                  key={order.id}
                  to="/orders"
                  className="flex items-center justify-between gap-3 p-3.5 border border-gray-200 rounded-xl hover:bg-gray-50 transition-colors"
                >
                  <div className="flex-1 min-w-0">
                    <p className="font-bold text-sm text-gray-900 truncate">{order.id}</p>
                    <p className="text-xs text-gray-600 truncate">{order.customer}</p>
                    <p className="text-xs text-gray-500 mt-0.5 truncate">{order.product}</p>
                  </div>
                  <div className="text-right shrink-0">
                    <p className="font-bold text-sm text-gray-900">{order.amount}</p>
                    <span
                      className={`inline-block mt-1 px-2.5 py-0.5 text-xs font-semibold rounded-full ${
                        order.status === "completed"
                          ? "bg-emerald-100 text-emerald-700"
                          : order.status === "pending"
                          ? "bg-amber-100 text-amber-800"
                          : "bg-blue-100 text-blue-700"
                      }`}
                    >
                      {order.status === "completed"
                        ? "Hoàn thành"
                        : order.status === "pending"
                        ? "Chờ xác nhận"
                        : "Đang xử lý"}
                    </span>
                  </div>
                </Link>
              ))
            )}
          </div>
        </div>

        <div className="bg-white rounded-2xl shadow-sm border border-gray-200 p-5">
          <h2 className="text-base font-bold text-gray-900 mb-4">Hoạt động gần đây</h2>
          <div className="space-y-3.5">
            {activities.length === 0 ? (
              <p className="text-sm text-gray-500 py-6 text-center">Chưa có hoạt động nào</p>
            ) : (
              activities.map((activity, idx) => {
                const IconComponent = activity.type === "order" ? ShoppingCart : Users;
                const bgColor = activity.type === "order" ? "bg-orange-100" : "bg-emerald-100";
                const iconColor = activity.type === "order" ? "text-orange-700" : "text-emerald-700";

                return (
                  <div key={idx} className="flex items-center gap-3.5">
                    <div
                      className={`w-10 h-10 ${bgColor} rounded-xl flex items-center justify-center shrink-0`}
                    >
                      <IconComponent size={18} className={iconColor} />
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="text-sm font-medium text-gray-900 truncate">
                        {activity.message}
                      </p>
                      <p className="text-xs text-gray-500">{activity.time}</p>
                    </div>
                  </div>
                );
              })
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
