local M = {}
--
local widget = require("widget")
--
-- The rectangle the strip aligns to.
--
-- In editor mode that is the page frame the editor draws as the green guide: the same
-- 480x320 box app.getPosition() maps design coordinates into, centred in the content.
-- With the editor off there is no guide, so the strip hugs the safe area's edges instead.
-- Exposed on the module because custom/components/thumbnailNavigation.lua places its opener
-- on the same rectangle.
local PAGE_W, PAGE_H = 480, 320

local function stage()
  local cw, ch = display.contentWidth, display.contentHeight
  if kwikGlobal and kwikGlobal.editor then
    return (cw - PAGE_W) / 2, (ch - PAGE_H) / 2, PAGE_W, PAGE_H
  end
  local sw = display.safeActualContentWidth or cw
  local sh = display.safeActualContentHeight or ch
  return (cw - sw) / 2, (ch - sh) / 2, sw, sh
end
M.stage = stage
--
local spacer = 10 --pixels distance between images
--
M.new = function(_params, naviListener)
  local UI            = _params.UI
  local app           = UI.scene.app
  --
  local excludedPages = _params.exclude or {}
  local instance      = {}
  local params        = _params or {}
  local sceneList     = {}
  local thumbW        = params.thumbnailWidth/4
  local thumbH        = params.thumbnailHeight/4
  local dire          = params.direction
  local currentPage   = UI.page

  --creates instance.group for the full navigation
  instance.group = display.newGroup()

  local function isIncluded(scene)
    for k = 1, #excludedPages do
      if (scene == excludedPages[k]) then
        return false
      end
    end
    return true
  end

  --Loads all images to the table
  for i = 1, #UI.props.scenes do
    local scene = UI.props.scenes[i]
    if isIncluded(scene) then
      table.insert(sceneList, scene)
    end
  end

  -- scrollview
  local sx, sy, sw, sh = stage()
  local band = (spacer * 2) + thumbH          -- thickness of a horizontal strip
  local side = thumbW + (spacer * 2)          -- thickness of a vertical strip
  local nTop, nLeft, nWidth, nHeight, nVert, nHor
  -- background
  local nTop1, nLeft1, nWidth1, nHeight1
  --
  if (dire == "top") then
    nTop, nLeft, nWidth, nHeight = sy, sx, sw, band
    nVert, nHor = true, false
    nTop1, nLeft1, nWidth1, nHeight1 = sy + band / 2, sx + sw / 2, sw, band
  elseif (dire == "bottom") then
    nTop, nLeft, nWidth, nHeight = sy + sh - band, sx, sw, band
    nVert, nHor = true, false
    nTop1, nLeft1, nWidth1, nHeight1 = sy + sh - band / 2, sx + sw / 2, sw, band
  elseif (dire == "left") then
    nTop, nLeft, nWidth, nHeight = sy, sx, side, sh
    nVert, nHor = false, true
    nTop1, nLeft1, nWidth1, nHeight1 = sy + sh / 2, sx + side / 2, side, sh
  elseif (dire == "right") then
    nTop, nLeft, nWidth, nHeight = sy, sx + sw - side, side, sh
    nVert, nHor = false, true
    nTop1, nLeft1, nWidth1, nHeight1 = sy + sh / 2, sx + sw - side / 2, side, sh
  end
  instance.stageW, instance.stageH = sw, sh

  -- print(nLeft1, nTop1, nWidth1, nHeight1)
  --creates the background
  local naviBackground = display.newRect(nLeft1, nTop1, nWidth1, nHeight1)
  naviBackground.alpha = params.alpha
  naviBackground:setFillColor(params.backColor[1] / 255, params.backColor[2] / 255, params.backColor[3] / 255)
  instance.group:insert(naviBackground)


  --create navigation
  local navItems = display.newGroup()
  local menuItemTap = function(event)
    local scene = event.target.scene
    print("",scene)
    event.target.instance:hide()
    if scene then
      if naviListener then
        naviListener()
      end
      app:showView("components."..scene..".index")
    end
    return true
  end

  --builds thumbnails
  local menuTab = {}
  for i = 1,#sceneList do
    local scene = sceneList[i]
    local path = system.pathForFile(app.props.thumbDir..scene..".png", UI.props.systemDir)
    if  path then
      menuTab[i] = display.newImageRect(app.props.thumbDir..scene..".png", UI.props.systemDir, thumbW, thumbH)
    else
      print(scene .. " does not exist!")
      menuTab[i] = display.newRect(0, 0, thumbW, thumbH)
    end

    menuTab[i].anchorX = 0
    menuTab[i].anchorY = 0.5
    if currentPage ~= scene then
      menuTab[i].scene = scene
    else
      menuTab[i]:setFillColor(1, 1, 1, 0.2)
    end
    menuTab[i]:addEventListener("tap", menuItemTap)

    menuTab[i].instance = instance

    -- navigation positioning
    if i == 1 then
      if dire == "bottom" then
        menuTab[i].x = spacer
        menuTab[i].y = (thumbH / 2) + (spacer / 2)
      elseif dire == "top" then
        menuTab[i].x = spacer
        menuTab[i].y = (thumbH / 2) + (spacer / 2) --0 + spacer + menuTab[i].y
      elseif dire == "left" then
        menuTab[i].x = spacer + menuTab[i].x
        menuTab[i].y = 0 + spacer + (menuTab[i].height / 2)
      elseif dire == "right" then
        menuTab[i].x = 0 + spacer + menuTab[i].x
        menuTab[i].y = 0 + spacer + (menuTab[i].height / 2)
      end
    else
      if dire == "bottom" then
        menuTab[i].x = menuTab[i - 1].x + spacer + menuTab[i - 1].width
        menuTab[i].y = menuTab[i - 1].y
      elseif dire == "top" then
        menuTab[i].x = menuTab[i - 1].x + spacer + menuTab[i - 1].width
        menuTab[i].y = (thumbH / 2) + (spacer / 2)
      elseif dire == "left" then
        menuTab[i].x = menuTab[i - 1].x
        menuTab[i].y = menuTab[i - 1].y + spacer + menuTab[i].height
      elseif dire == "right" then
        menuTab[i].x = menuTab[i - 1].x
        menuTab[i].y = menuTab[i - 1].y + spacer + menuTab[i].height
      end
    end

    navItems:insert(menuTab[i])
  end

  -- Scroll objects
  --Position of the scrollview
  local scrollView =
    widget.newScrollView {
    top                      = nTop,
    left                     = nLeft,
    width                    = nWidth,
    height                   = nHeight,
    hideScrollBar            = false,
    hideBackground           = true,
    verticalScrollDisabled   = nVert,
    horizontalScrollDisabled = nHor
    --bgColor                = { 255,255,255,255 }
  }
  scrollView:insert(navItems)
  instance.group:insert(scrollView)
  instance.scrollView = scrollView
  instance.navItems = navItems

  --do not allow swipe of the next/previous page
  instance.group:addEventListener("touch", function(event) return true end)

  function instance:getItems()
    return self.navItems
  end

  function instance:hide ()
    self.group.alpha = 0
    self.isVisible = false
    M.isVisible = false
  end

  function instance:show()
    self.group.alpha = 1
    self.isVisible = true
    M.isVisible = true
    --calculates current page in the scroll
    local function getIndex ()
      for i = 1, #sceneList do
        if (sceneList[i] == currentPage) then
          return i
        end
      end
    end

    local index = getIndex()
    local amount = 0
    if (dire == "bottom" and self.scrollView.width > self.stageW) then
      amount = (((index - 1) * spacer) + ((index - 1) * thumbW))
      self.scrollView:scrollToPosition {x = amount * -1, y = nil}
    elseif (dire == "top" and self.scrollView.width > self.stageW) then
      amount = (((index - 1) * spacer) + ((index - 1) * thumbW))
      self.scrollView:scrollToPosition {x = amount * -1, y = nil}
    elseif (dire == "left" and self.scrollView.width > self.stageH) then
      amount = (((index - 1) * spacer) + ((index - 1) * thumbH))
      self.scrollView:scrollToPosition {x = nil, y = amount * -1}
    elseif (dire == "right" and self.scrollView.width > self.stageH) then
      amount = (((index - 1) * spacer) + ((index - 1) * thumbH))
      self.scrollView:scrollToPosition {x = nil, y = amount * -1}
    end

    --starts a timer. If nothing is pressed in 5 seconds, hide the panel
    local function hideAgain()
      if self.group.alpha == 1 then
        self:hide()
      end
    end
    --
    self.timer = timer.performWithDelay( 5000, hideAgain )
  end

  -- pageAction.lua calls show()/hide() on the MODULE (it cannot know which page's
  -- instance exists), while the instance API stays the same. So the module keeps the
  -- last instance it built and mirrors its visibility: one source of truth, so a page
  -- change that hides the panel (thumbnailNavigation:didShow) cannot leave the
  -- page.showHideNavigation toggle inverted.
  instance.isVisible = false
  M.instance = instance
  return instance
end

function M.show()
  if M.instance then M.instance:show() end
  M.isVisible = true
end

function M.hide()
  if M.instance then M.instance:hide() end
  M.isVisible = false
end

return M
