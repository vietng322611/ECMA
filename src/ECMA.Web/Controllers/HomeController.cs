using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using ECMA.Web.Models;
using ECMA.Web.Services;
using EMCA.Application.DTOs;
using EMCA.Application.Services;

namespace ECMA.Web.Controllers;

[Route("")]
public class HomeController(PublicEventService publicEvents) : Controller
{
    // FR-SRCH-01: public event search for Guests and every role.
    [HttpGet("")]
    public async Task<IActionResult> Index()
    {
        var request = new PublicEventSearchRequest(this.RawQuery("keyword"), this.RawQuery("type"), this.RawQuery("from"), this.RawQuery("to"), this.RawQuery("page"));
        var result = await publicEvents.SearchAsync(request, HttpContext.RequestAborted);
        if (!result.IsSuccess) Response.StatusCode = StatusCodes.Status400BadRequest;
        return View(new PublicEventSearchViewModel
        {
            Keyword = Single(request.Keyword), Type = Single(request.Type), From = Single(request.From), To = Single(request.To),
            Page = result.Value?.Page ?? 1, ErrorMessage = result.Error?.Message, Events = result.Value?.Items ?? []
        });
    }

    private static string? Single(string? raw) => raw == QueryParameters.MultipleValues ? null : raw;

    [HttpGet("privacy")]
    public IActionResult Privacy()
    {
        return View();
    }

    [Route("error"), ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
    }

    // Rendered through UseStatusCodePagesWithReExecute for responses that would otherwise be an empty body.
    [Route("status/{code:int}"), ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Status(int code)
    {
        var statusCode = code is >= 400 and < 600 ? code : StatusCodes.Status404NotFound;
        Response.StatusCode = statusCode;
        return View("StatusMessage", new StatusMessageViewModel
        {
            StatusCode = statusCode,
            Message = statusCode switch
            {
                StatusCodes.Status404NotFound => "Trang bạn tìm không tồn tại hoặc đã bị di chuyển.",
                StatusCodes.Status403Forbidden => "Bạn không có quyền thực hiện thao tác này.",
                StatusCodes.Status405MethodNotAllowed => "Phương thức gửi lên không được hỗ trợ cho địa chỉ này.",
                StatusCodes.Status410Gone => "Nội dung này đã bị gỡ bỏ.",
                _ => "Yêu cầu không thể xử lý. Vui lòng thử lại."
            },
            BackUrl = "/",
            BackLabel = "Về trang tra cứu sự kiện"
        });
    }
}
