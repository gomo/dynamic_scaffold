# frozen_string_literal: true

require 'rails_helper'
RSpec.describe SpecsController, type: :controller do
  delegate :dynamic_scaffold, to: :controller
  let :shop do
    FactoryBot.create(:shop)
  end
  describe 'Update' do
    it 'should success request edit action' do
      controller.class.send(:dynamic_scaffold, Shop) {}

      get :edit, params: { locale: :en, id: shop.id }
      expect(response).to be_successful
      expect(response).to render_template(:edit)
    end

    it 'should fail on without name value.' do
      controller.class.send(:dynamic_scaffold, Shop) {}

      patch :update, params: { locale: :en, id: shop.id, shop: {
        id: shop.id,
        name: ''
      } }

      expect(assigns(:record).errors[:name].length).to eq 2
      expect(response).to render_template(:edit)
      expect(response).not_to redirect_to specs_path
    end

    it 'should success' do
      controller.class.send(:dynamic_scaffold, Shop) do |c|
        c.form.item(:text_field, :name).label 'Shop Name'
        c.form.item(:text_field, :memo)
        c.form.item(:text_field, :category_id)
        c.form.item(:collection_check_boxes, :state_ids, State.all, :id, :name)
        c.form.item(:text_field, :status)
      end

      category = FactoryBot.create(:category)
      states = FactoryBot.create_list(:state, 2)
      patch :update, params: { locale: :en, id: shop.id, shop: {
        id: shop.id,
        name: 'udpate',
        memo: 'udpate udpate udpate',
        category_id: category.id,
        state_ids: states.pluck(:id),
        status: Shop.statuses.keys.second
      } }

      updated_shop = assigns(:record)
      updated_shop.reload
      expect(updated_shop.name).to eq 'udpate'
      expect(updated_shop.memo).to eq 'udpate udpate udpate'
      expect(updated_shop.category_id).to eq category.id
      expect(updated_shop.states.pluck(:id)).to match_array states.pluck(:id)
      expect(updated_shop.status).to eq Shop.statuses.keys.second

      expect(response).to redirect_to specs_path
    end

    context 'when validation fails after the associations are changed' do
      render_views

      let(:old_state) { FactoryBot.create(:state) }
      let(:new_state) { FactoryBot.create(:state) }
      let(:invalid_params) do
        { locale: :en, id: shop.id, shop: { id: shop.id, name: '', memo: 'edited memo', state_ids: [new_state.id] } }
      end

      before do
        shop.update!(states: [old_state])
        controller.class.send(:dynamic_scaffold, Shop) do |c|
          c.form.item(:text_field, :name)
          c.form.item(:text_field, :memo)
          c.form.item(:collection_check_boxes, :state_ids, State.all, :id, :name)
          c.form.item :cocoon, :shop_memos do |form|
            form.item(:hidden_field, :id)
            form.item(:text_field, :title)
          end
        end
      end

      def expect_shop_unchanged
        saved_shop = Shop.find(shop.id)
        expect(saved_shop.name).to eq shop.name
        expect(saved_shop.state_ids).to eq [old_state.id]
      end

      it 'should not save the associations.' do
        patch :update, params: invalid_params

        expect(response).to render_template(:edit)
        expect_shop_unchanged
      end

      it 'should render the submitted values and the errors.' do
        patch :update, params: invalid_params

        html = Nokogiri::HTML(response.body)
        expect(html.at_css('input[name="shop[name]"]')['value']).to eq ''
        expect(html.at_css('input[name="shop[memo]"]')['value']).to eq 'edited memo'
        checked = html.css('input[type="checkbox"][name="shop[state_ids][]"][checked]').map {|e| e['value'] }
        expect(checked).to eq [new_state.id.to_s]
        expect(response.body).to include assigns(:record).errors.full_messages_for(:name).first
      end

      it 'should not save the associations inside an outer transaction.' do
        controller.define_singleton_method(:update) { Shop.transaction { super() } }
        patch :update, params: invalid_params

        expect(response).to render_template(:edit)
        expect_shop_unchanged
      end

      it 'should roll back the changes made in the block.' do
        prev_state_ids = nil
        block_state_ids = nil
        controller.define_singleton_method(:update) do
          super() do |record, prev_values|
            prev_state_ids = prev_values[:state_ids]
            block_state_ids = record.state_ids
            record.shop_memos.create!(title: 'title', body: 'body')
          end
        end
        patch :update, params: invalid_params

        expect(prev_state_ids).to eq [old_state.id]
        expect(block_state_ids).to eq [new_state.id]
        expect(response).to render_template(:edit)
        expect_shop_unchanged
        expect(ShopMemo.count).to eq 0
        # The form must not refer to the rolled back row as an existing one.
        expect(assigns(:record).shop_memos.first).to be_new_record
        html = Nokogiri::HTML(response.body)
        expect(html.at_css('input[name="shop[shop_memos_attributes][0][title]"]')['value']).to eq 'title'
        expect(html.at_css('input[name="shop[shop_memos_attributes][0][id]"]')['value']).to be_blank
      end
    end

    it 'should keep the response of the block that rolls back by itself.' do
      controller.class.send(:dynamic_scaffold, Shop) {|c| c.form.item(:text_field, :name) }
      controller.define_singleton_method(:update) do
        super() do
          redirect_to '/canceled'
          raise ActiveRecord::Rollback
        end
      end
      patch :update, params: { locale: :en, id: shop.id, shop: { name: 'updated' } }

      expect(response).to redirect_to '/canceled'
      expect(Shop.find(shop.id).name).to eq shop.name
    end
  end
end
