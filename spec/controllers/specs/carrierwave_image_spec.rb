# frozen_string_literal: true

require 'rails_helper'
RSpec.describe SpecsController, type: :controller do
  delegate :dynamic_scaffold, to: :controller
  describe 'carrierwave_image' do
    render_views

    [
      ['width only', { preview_max_size: { width: '680px' } }, ' max-width: 680px;'],
      ['height only', { preview_max_size: { height: '300px' } }, ' max-height: 300px;'],
      ['width and height', { preview_max_size: { width: '680px', height: '300px' } },
       ' max-width: 680px;max-height: 300px;'],
      ['unspecified', {}, '']
    ].each do |description, options, expected_style|
      context "with preview_max_size #{description}" do
        before do
          controller.class.send(:dynamic_scaffold, Shop) do |c|
            c.form.item(:carrierwave_image, :image, options.dup)
          end
        end

        it 'renders the new form before an image is selected' do
          get :new, params: { locale: :en }

          expect(response).to be_successful
          preview = Nokogiri::HTML(response.body).at_css('.js-ds-image-preview img')
          expect(preview['src']).to eq('')
          expect(preview.parent['style']).to eq("overflow: hidden;#{expected_style}")
        end

        it 'renders the edit form with the existing image preview' do
          shop = FactoryBot.create(:shop)
          File.open(Rails.root.join('..', '..', 'spec', 'fixtures', 'images', '150x150.png')) do |image|
            shop.update!(image: image)
          end

          get :edit, params: { locale: :en, id: shop.id }

          expect(response).to be_successful
          preview = Nokogiri::HTML(response.body).at_css('.js-ds-image-preview img')
          expect(preview['src']).to eq(shop.image.url)
          expect(preview.parent['style']).to eq("overflow: hidden;#{expected_style}")
        ensure
          shop&.image&.remove!
        end
      end
    end

    it 'should display additional elements on the page.' do
      controller.class.send(:dynamic_scaffold, Shop) do |c|
        c.form.item :carrierwave_image, :image
      end
      get :new, params: { locale: :en }
      doc = Nokogiri::HTML(response.body)

      # wrapper
      wrappers = doc.css('.js-ds-image-wrapper')
      expect(wrappers.length).to eq 1
      wrapper = wrappers.first

      # preview
      expect(wrapper.css('.js-ds-image-preview').length).to eq 1

      # file input
      expect(wrapper.css('.js-ds-image').length).to eq 1
      file = wrapper.css('.js-ds-image').first
      expect(file.name).to eq 'input'
      expect(file.attribute('type').value).to eq 'file'

      # remove_flag
      expect(wrapper.css('.js-ds-image-remove-flag').length).to eq 1
      flag = wrapper.css('.js-ds-image-remove-flag').first
      expect(flag.name).to eq 'input'
      expect(flag.attribute('type').value).to eq 'hidden'
      expect(flag.attribute('value').value).to eq '1'
    end

    it 'should be able to upload images.' do
      controller.class.send(:dynamic_scaffold, Shop) do |c|
        c.form.item(:carrierwave_image, :image)
        c.form.item(:text_field, :name)
        c.form.item(:text_field, :memo)
        c.form.item(:text_field, :category_id)
        c.form.item(:text_field, :status)
      end

      category = FactoryBot.create(:category)

      expect do
        image = Rack::Test::UploadedFile.new(
          Rails.root.join('..', '..', 'spec', 'fixtures', 'images', '150x150.png')
        )
        post :create, params: { locale: :en, shop: {
          image: image,
          name: 'foobar',
          category_id: category.id,
          status: Shop.statuses.keys.first
        } }
      end.to change(Shop, :count).by(1)
      shop = assigns(:record)
      expect(shop.image.file).not_to be nil

      # removable
      patch :update, params: { locale: :en, id: shop.id, shop: {
        id: shop.id,
        remove_image: '1'
      } }
      shop = assigns(:record)
      expect(shop.image.file).to be nil
    end

    [
      [nil, [150, 100]],
      [{ width: 100, height: 80, x: 20, y: 10 }, [100, 80]]
    ].each do |crop, expected_dimensions|
      it "stores the expected image dimensions #{expected_dimensions.inspect} with crop #{crop.inspect}" do
        controller.class.send(:dynamic_scaffold, Shop) do |c|
          c.form.item(:carrierwave_image, :image, cropper: true)
          c.form.item(:text_field, :name)
          c.form.item(:text_field, :category_id)
          c.form.item(:text_field, :status)
        end
        category = FactoryBot.create(:category)

        Tempfile.create(['carrierwave-resize', '.png']) do |file|
          image = MiniMagick::Image.open(Rails.root.join('..', '..', 'spec', 'fixtures', 'images', '150x150.png'))
          image.resize('300x200!')
          image.write(file.path)
          post :create, params: { locale: :en, shop: {
            name: 'resize test', category_id: category.id, status: 'draft',
            cropper_image: crop&.to_json,
            image: Rack::Test::UploadedFile.new(file.path, 'image/png')
          }.compact }

          expect(response).to have_http_status(:redirect)
          shop = assigns(:record).reload
          stored_path = shop.image.current_path
          expect(File).to exist(stored_path)
          expect(MiniMagick::Image.open(stored_path).dimensions).to eq(expected_dimensions)

          patch :update, params: { locale: :en, id: shop.id, shop: { remove_image: '1' } }
          expect(assigns(:record).reload.image_identifier).to be_nil
          expect(File).not_to exist(stored_path)
        end
      end
    end

    it 'should be able to dispable remove.' do
      controller.class.send(:dynamic_scaffold, Shop) do |c|
        c.form.item :carrierwave_image, :image, removable: false
        c.form.item(:text_field, :name)
        c.form.item(:text_field, :memo)
        c.form.item(:text_field, :category_id)
        c.form.item(:text_field, :status)
      end
      get :new, params: { locale: :en }
      doc = Nokogiri::HTML(response.body)

      wrapper = doc.css('.js-ds-image-wrapper').first
      # remove_flag
      expect(wrapper.css('.js-ds-image-remove').length).to eq 0
      expect(wrapper.css('.js-ds-image-remove-flag').length).to eq 0

      shop = FactoryBot.create(:shop)
      shop.image = Rails.root.join('..', '..', 'spec', 'fixtures', 'images', '150x150.png').open
      shop.save!

      patch :update, params: { locale: :en, id: shop.id, shop: {
        id: shop.id,
        remove_image: '1'
      } }
      shop = assigns(:record)
      expect(shop.image.file).not_to be nil
    end
  end
end
